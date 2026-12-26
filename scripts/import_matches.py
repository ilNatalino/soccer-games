import argparse
import json
import os
import re
import socket
import ssl
import unicodedata
from collections import deque
from datetime import date, datetime, timedelta
from pathlib import Path
from random import Random, choice
from tempfile import NamedTemporaryFile
from time import sleep
from urllib.error import HTTPError, URLError
from urllib.parse import quote
from urllib.request import Request, urlopen
from zoneinfo import ZoneInfo


REPO = Path(__file__).resolve().parents[1]
OUTPUT = REPO / 'src' / 'strikerapi'
CALENDAR = REPO / 'src' / 'calendar.json'
ENV_FILE = REPO / '.env'
NAME_OVERRIDES = REPO / 'src' / 'strikerapi-name-overrides.json'
NAME_REVIEW = REPO / 'src' / 'strikerapi-name-review.json'
SEASONS = REPO / 'data' / 'strikerapi-seasons'
# Da questa stagione StrikerAPI ha le formazioni di tutte le partite: https://strikerapi.com/serie-a
FIRST_CANDIDATE_SEASON = 2007
SEASON_MATCHES = 380
SEASON_PAGE_SIZE = 50
# StrikerAPI conta le richieste per minuto: https://strikerapi.com/docs#rate-limits
RATE_LIMIT_WAIT = 60


def request_data(tool, key, **params):
    request = Request(
        f'https://mcp.strikerapi.com/v1/seriea/{tool}',
        data=json.dumps(params).encode(),
        headers={'Content-Type': 'application/json'},
    )
    request.add_unredirected_header('X-API-Key', key)
    attempts = 2
    for attempt in range(attempts):
        try:
            with urlopen(request, timeout=20) as response:
                return response.read()
        except HTTPError as error:
            if tool == 'get_lineups' and error.code == 404:
                raise ValueError('formazione non disponibile') from None
            if error.code == 429 and attempt + 1 < attempts:
                retry_after = (error.headers or {}).get('Retry-After', '')
                sleep(max(int(retry_after) if retry_after.isdecimal() else 0, RATE_LIMIT_WAIT))
                continue
            raise RuntimeError(f'StrikerAPI: HTTP {error.code} per {tool}.') from None
        except (URLError, TimeoutError, socket.timeout) as error:
            reason = error.reason if isinstance(error, URLError) else error
            if isinstance(reason, (TimeoutError, socket.timeout)):
                if attempt + 1 < attempts:
                    continue
                detail = 'tempo di attesa della risposta scaduto.'
            elif isinstance(reason, socket.gaierror):
                detail = 'DNS: impossibile risolvere mcp.strikerapi.com. Verifica che il comando abbia accesso alla rete.'
            elif isinstance(reason, ssl.SSLCertVerificationError):
                detail = 'verifica del certificato HTTPS fallita.'
            else:
                detail = f'errore di rete ({type(reason).__name__}).'
            raise RuntimeError(f'StrikerAPI: {tool}: {detail}') from None


def validate_game(game, game_id, day, score):
    if game['game_id'] != game_id or game['date'] != day:
        raise ValueError('partita diversa da quella richiesta')
    if (game['home']['score'], game['away']['score']) != score:
        raise ValueError('risultato diverso dal referto del club')
    if not all(isinstance(game[side]['name'], str) and game[side]['name'].strip() for side in ('home', 'away')):
        raise ValueError('nome della squadra mancante')


def validate_lineup(lineup, game_id, side):
    starters = lineup.get('starting_xi', [])
    if len(starters) != 11 or len({player['player_id'] for player in starters}) != 11:
        raise ValueError('attesi undici titolari distinti')
    formation = lineup.get('formation') or ''
    if not re.fullmatch(r'[1-5](?:-[1-5])+', formation) or sum(map(int, formation.split('-'))) != 10:
        raise ValueError('modulo mancante o non valido')
    if not all(player.get('position') for player in starters):
        if {player.get('formation_place') for player in starters} != set(range(1, 12)):
            raise ValueError('posizioni dei titolari mancanti o non valide')

    jerseys = set()
    for player in starters:
        jersey = player.get('jersey') or ''
        name = unicodedata.normalize('NFD', player.get('name') or '').upper()
        goals = player.get('goals')
        if not re.fullmatch(r'[0-9]{1,3}', jersey) or not re.search(r'[A-Z]', name):
            raise ValueError('nome o numero di maglia mancante')
        if int(jersey) in jerseys:
            raise ValueError('numeri di maglia duplicati')
        if type(goals) is not int or goals < 0:
            raise ValueError('dato sui gol mancante o non valido')
        jerseys.add(int(jersey))

    if game_id == '278524' and side == 'away':
        scorers = {int(player['jersey']) for player in starters if player['goals'] > 0}
        if scorers != {5, 8, 13, 22}:
            raise ValueError('marcatori del derby discordanti con il referto')


def save_response(path, raw_response):
    path.parent.mkdir(parents=True, exist_ok=True)
    with NamedTemporaryFile(dir=path.parent, delete=False) as temporary:
        temporary_path = Path(temporary.name)
        try:
            temporary.write(raw_response)
            temporary.close()
            temporary_path.replace(path)
        finally:
            temporary_path.unlink(missing_ok=True)


def fetch_calendar_match(key, game_id, fixture=None):
    match = json.loads(request_data('get_lineups', key, game_id=game_id))['data']
    game = match['game']
    if game['status'] != 'final':
        raise ValueError('partita non conclusa')
    expected = game if fixture is None else fixture
    score = expected['home']['score'], expected['away']['score']
    if any(type(goals) is not int or goals < 0 for goals in score):
        raise ValueError('risultato mancante o non valido')
    date.fromisoformat(expected['date'])
    validate_game(game, game_id, expected['date'], score)

    lineups = {team.get('team_id'): team for team in match.get('lineups') or []}
    valid_lineups = {}
    errors = []
    for side in ('home', 'away'):
        team = game[side]
        lineup = lineups.get(team['team_id'], {})
        try:
            validate_lineup(lineup, game_id, side)
        except (KeyError, TypeError, ValueError) as error:
            errors.append(f'{team["name"]}: {error}')
        else:
            valid_lineups[side] = lineup
    if not valid_lineups:
        raise ValueError(f'nessuna formazione valida ({", ".join(errors)})')

    teams = {side: {field: game[side][field] for field in ('team_id', 'name', 'score')}
             for side in ('home', 'away')}
    quiz_side = choice(tuple(valid_lineups))
    lineup = valid_lineups[quiz_side]
    player_fields = ('player_id', 'name', 'jersey', 'position', 'formation_place', 'goals')
    return {'data': {
        'game': {'game_id': game_id, 'date': game['date'], **teams},
        'quiz_side': quiz_side,
        'lineups': [{
            'team_id': lineup['team_id'],
            'formation': lineup['formation'],
            'starting_xi': [{field: player.get(field) for field in player_fields}
                            for player in lineup['starting_xi']],
        }],
    }}


def save_json(path, data):
    save_response(path, (json.dumps(data, ensure_ascii=False, indent=2, sort_keys=True) + '\n').encode())


def read_json(path, default):
    return json.loads(path.read_bytes()) if path.is_file() else default


def local_short_name(name):
    words = name.split()
    return ' '.join(words[1:]) if len(words) > 1 else ' '.join(words)


def needs_name_review(name):
    return len(name.split()) > 2 or '-' in name


def has_name_override(overrides, player_id, team_id):
    override = overrides.get(str(player_id))
    return isinstance(override, dict) and override.get('team_id') in (None, str(team_id))


def fixture_summary(game):
    try:
        return {
            'game_id': game['game_id'],
            'date': game['date'],
            **{side: {field: game[side][field] for field in ('team_id', 'name', 'score')} for side in ('home', 'away')},
        }
    except (KeyError, TypeError):
        return None


def season_fixtures(key, season, current_season, rng):
    path = SEASONS / f'{season}.json'
    if season != current_season and path.is_file():
        return json.loads(path.read_bytes())
    offset = 0 if season == current_season else rng.randrange(SEASON_MATCHES - SEASON_PAGE_SIZE + 1)
    page = json.loads(request_data(
        'list_games', key, season=season, status='final', limit=SEASON_PAGE_SIZE, offset=offset,
    ))['data']
    games = [summary for summary in map(fixture_summary, page['games']) if summary is not None]
    record = {'season': season, 'offset': offset, 'games': games, 'rejected': {}}
    if season != current_season and games:
        save_json(path, record)
    return record


def reject_fixture(record, game_id, reason, current_season):
    record['games'] = [game for game in record['games'] if game['game_id'] != game_id]
    record.setdefault('rejected', {})[game_id] = reason
    if record['season'] != current_season:
        save_json(SEASONS / f'{record["season"]}.json', record)


def save_match(match, short_names, overrides, review, day):
    game = match['data']['game']
    team = game[match['data']['quiz_side']]
    added = False
    for player in match['data']['lineups'][0]['starting_xi']:
        player_id = str(player['player_id'])
        if player_id not in short_names:
            short_names[player_id] = local_short_name(player['name'])
            if (needs_name_review(player['name']) and player_id not in review
                    and not has_name_override(overrides, player_id, team['team_id'])):
                review[player_id] = {
                    'name': player['name'], 'short_name': short_names[player_id],
                    'team_id': team['team_id'], 'team': team['name'],
                    'game_id': game['game_id'], 'date': day,
                }
                added = True
        player['short_name'] = short_names[player_id]
    save_response(OUTPUT / f'game-{quote(game["game_id"], safe="")}.json',
                  json.dumps(match, ensure_ascii=False).encode())
    if added:
        save_json(NAME_REVIEW, review)


def fill_calendar(key, today):
    calendar = json.loads(CALENDAR.read_bytes())
    overrides = read_json(NAME_OVERRIDES, {})
    review = read_json(NAME_REVIEW, {})
    pending_review = {player_id: entry for player_id, entry in review.items()
                      if not has_name_override(overrides, player_id, entry.get('team_id'))}
    if pending_review != review:
        review = pending_review
        save_json(NAME_REVIEW, review)

    available = set()
    short_names = {}
    for path in OUTPUT.glob('*.json'):
        match = json.loads(path.read_bytes())['data']
        game = match['game']
        available.add(game['game_id'])
        quiz_team_id = game[match.get('quiz_side', 'away')]['team_id']
        for lineup in match.get('lineups') or []:
            if lineup['team_id'] != quiz_team_id:
                continue
            for player in lineup.get('starting_xi') or []:
                short_name = player.get('short_name')
                if isinstance(short_name, str) and short_name.strip():
                    short_names[str(player['player_id'])] = short_name.strip()
    days = [(today + timedelta(days=offset)).isoformat() for offset in range(-7, 9)]
    missing_days = deque(day for day in days if day not in calendar)
    downloaded = 0
    for day in days:
        game_id = calendar.get(day)
        if game_id is not None and game_id not in available:
            save_match(fetch_calendar_match(key, game_id), short_names, overrides, review, day)
            available.add(game_id)
            downloaded += 1

    new_dates = 0
    rng = Random(today.toordinal())
    current_season = today.year if today.month >= 8 else today.year - 1
    seasons = list(range(FIRST_CANDIDATE_SEASON, current_season + 1))
    records = {}
    used = set(calendar.values())
    while missing_days and seasons:
        season = rng.choice(seasons)
        if season not in records:
            records[season] = season_fixtures(key, season, current_season, rng)
        record = records[season]
        options = [game for game in record['games'] if game['game_id'] not in used]
        if not options:
            seasons.remove(season)
            continue
        fixture = rng.choice(options)
        game_id = fixture['game_id']
        day = missing_days[0]
        if game_id not in available:
            try:
                match = fetch_calendar_match(key, game_id, fixture)
            except (KeyError, TypeError, ValueError) as error:
                print(f'Partita {game_id} scartata: {error}')
                reject_fixture(record, game_id, str(error), current_season)
                continue
            save_match(match, short_names, overrides, review, day)
            available.add(game_id)
            downloaded += 1
        missing_days.popleft()
        calendar[day] = game_id
        used.add(game_id)
        new_dates += 1
        save_response(CALENDAR, (json.dumps(calendar, indent=2, sort_keys=True) + '\n').encode())
        print(f'{day}: assegnata la partita {game_id}')

    if missing_days:
        raise ValueError(f'partite valide insufficienti per {", ".join(missing_days)}')
    print(f'{days[0]} – {days[-1]}: {len(days)} sfide pronte, {new_dates} date aggiunte, {downloaded} formazioni scaricate.')


def read_key(parser, key_file):
    try:
        key = key_file.expanduser().read_text().strip() if key_file else os.environ.get('STRIKERAPI_KEY', '').strip()
        if not key and key_file is None and ENV_FILE.is_file():
            entries = (line.partition('=') for line in ENV_FILE.read_text().splitlines())
            key = next((value.strip() for name, _, value in entries if name.strip() == 'STRIKERAPI_KEY'), '')
    except OSError:
        parser.error('impossibile leggere il file della chiave')
    if not key or any(character.isspace() for character in key):
        parser.error(f'compila STRIKERAPI_KEY in {ENV_FILE.name}, impostala nell’ambiente o usa --key-file')
    return key


def main():
    parser = argparse.ArgumentParser(description='Completa il calendario da oggi −7 a oggi +8 con StrikerAPI.')
    parser.add_argument('--key-file', type=Path, help='File privato contenente la chiave StrikerAPI')
    args = parser.parse_args()
    key = read_key(parser, args.key_file)

    try:
        fill_calendar(key, datetime.now(ZoneInfo('Europe/Rome')).date())
    except (KeyError, TypeError, ValueError, RuntimeError, OSError) as error:
        parser.exit(1, f'Importazione calendario fallita: {error}\n')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
