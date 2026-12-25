import argparse
import json
import re
import unicodedata
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from datetime import date, datetime, timedelta
from decimal import ROUND_HALF_UP, Decimal
from pathlib import Path
from random import Random
from urllib.parse import urlencode
from urllib.request import Request, urlopen
from zoneinfo import ZoneInfo

if __package__:
    from scripts.import_matches import read_json, read_key, request_data, save_json
else:
    from import_matches import read_json, read_key, request_data, save_json


REPO = Path(__file__).resolve().parents[1]
DATA = REPO / 'data' / 'players'
PUBLIC = REPO / 'src' / 'players'
# StrikerAPI has shot maps from this season on.
FIRST_SEASON = 2012
PLAYERS_PER_SEASON = 20
MIN_GAMES = 20
RESERVE = 500
LEADERS_COST, PROFILE_COST, SHOTS_COST, LINEUP_COST = 5, 5, 10, 5
ROLES = ('difensore', 'centrocampista', 'attaccante')
STRIKER_ROLES = {'attaccante', 'centravanti', 'punta centrale', 'prima punta', 'seconda punta'}
TEAM_NAMES = {'Internazionale': 'Inter', 'AC Milan': 'Milan', 'AS Roma': 'Roma'}
PLAIN_LETTERS = str.maketrans({
    'ø': 'o', 'Ø': 'O', 'đ': 'd', 'Đ': 'D', 'ð': 'd', 'Ð': 'D', 'ł': 'l', 'Ł': 'L', 'ı': 'i',
    'æ': 'ae', 'Æ': 'Ae', 'œ': 'oe', 'Œ': 'Oe', 'þ': 'th', 'Þ': 'Th', 'ß': 'ss', 'ẞ': 'Ss',
})
OVERRIDES = {
    'name': lambda value: isinstance(value, str) and bool(value.strip()),
    'role': lambda value: value in ROLES,
    'foot': lambda value: value in ('destro', 'mancino', 'ambidestro'),
    'nationality': lambda value: isinstance(value, str) and bool(value.strip()),
    'birth_year': lambda value: type(value) is int and 1900 < value < 2100,
    'jersey': lambda value: isinstance(value, str) and bool(re.fullmatch(r'[0-9]{1,3}', value)),
    'penalties_scored': lambda value: type(value) is int and value >= 0,
    'penalties_missed': lambda value: type(value) is int and value >= 0,
}
# Wikidata: a free query service, and a User-Agent that names nobody.
WIKIDATA_URL = 'https://query-next.wikidata.org/sparql'
WIKIDATA_QUERY = '''PREFIX wd: <http://www.wikidata.org/entity/>
PREFIX wdt: <http://www.wikidata.org/prop/direct/>
PREFIX p: <http://www.wikidata.org/prop/>
PREFIX ps: <http://www.wikidata.org/prop/statement/>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
SELECT DISTINCT ?i ?v WHERE { ?i p:P54/ps:P54 ?c . ?c wdt:P17 wd:Q38 . ?i wdt:P106 wd:Q937857 . %s }'''
# Names, birth dates, national team, position.
WIKIDATA_PARTS = (
    '?i rdfs:label ?v FILTER(LANG(?v) IN ("en", "mul", "it"))',
    '?i wdt:P569 ?v',
    '?i wdt:P1532 ?x . ?x rdfs:label ?v FILTER(LANG(?v)="it")',
    '?i wdt:P413 ?x . ?x rdfs:label ?v FILTER(LANG(?v)="it")',
)


def plain_letters(name):
    return unicodedata.normalize('NFC', name).translate(PLAIN_LETTERS)


def without_accents(name):
    decomposed = unicodedata.normalize('NFD', plain_letters(name))
    return ''.join(char for char in decomposed if not unicodedata.combining(char)).casefold()


def match_key(name):
    return ' '.join(without_accents(name).replace('-', ' ').split())


def select_players(goals, assists):
    players = {}
    for stat, rows in (('goals', goals), ('assists', assists)):
        for row in rows:
            player = players.setdefault(row['player_id'], {**row, 'goals': 0, 'assists': 0})
            player[stat] = row['value']
    eligible = [player for player in players.values()
                if player['games'] >= MIN_GAMES and player.get('position') != 'Goalkeeper'
                and '/' not in player['team']]
    eligible.sort(key=lambda player: (-(3 * player['goals'] + player['assists']) / player['games'],
                                      player['player_id']))
    return eligible[:PLAYERS_PER_SEASON]


def jerseys(record):
    found = {}
    for lineup in record['lineups'].values():
        for player_id, jersey in (lineup or {}).get('jerseys', {}).items():
            found.setdefault(player_id, jersey)
    return found


def next_lineup(record, players):
    """The game, not asked for yet, where most of the players still without a number took a shot."""
    if len(record['lineups']) >= len(players):
        return None
    found = jerseys(record)
    games = Counter(
        game_id
        for player in players if player['player_id'] not in found
        for game_id in {shot['game_id'] for shot in record['shots'].get(player['player_id'], [])}
        if game_id not in record['lineups']
    )
    return min(games, key=lambda game_id: (-games[game_id], game_id)) if games else None


def missing_cost(record):
    if 'goals' not in record or 'assists' not in record:
        missing_leaders = ('goals' not in record) + ('assists' not in record)
        return missing_leaders * LEADERS_COST + PLAYERS_PER_SEASON * (PROFILE_COST + SHOTS_COST + LINEUP_COST)
    players = select_players(record['goals'], record['assists'])
    ids = [player['player_id'] for player in players]
    profiles = sum(player_id not in record['profiles'] for player_id in ids)
    shots = sum(player_id not in record['shots'] for player_id in ids)
    lineups = len(players) - len(record['lineups']) if shots or next_lineup(record, players) else 0
    return profiles * PROFILE_COST + shots * SHOTS_COST + lineups * LINEUP_COST


def credits_remaining(key):
    request = Request('https://mcp.strikerapi.com/v1/balance')
    request.add_unredirected_header('X-API-Key', key)
    with urlopen(request, timeout=20) as response:
        return json.loads(response.read())['data']['credits_remaining']


def parse_tsv(text):
    cells = []
    for line in text.splitlines()[1:]:
        item, value = line.split('\t')
        literal = re.fullmatch(r'"(.*)"(?:@[\w-]+|\^\^<.*>)?', value)
        value = re.sub(r'\\(.)', r'\1', literal.group(1)) if literal else value.strip('<>')
        cells.append((item.strip('<>'), value))
    return cells


def fetch_wikidata():
    def fetch(part):
        request = Request(
            WIKIDATA_URL,
            data=urlencode({'query': WIKIDATA_QUERY % part}).encode(),
            headers={'Accept': 'text/tab-separated-values', 'User-Agent': 'football-facts-script/1.0'},
        )
        with urlopen(request, timeout=60) as response:
            return parse_tsv(response.read().decode())

    with ThreadPoolExecutor(len(WIKIDATA_PARTS)) as pool:
        return tuple(pool.map(fetch, WIKIDATA_PARTS))


def match_wikidata(players, wikidata):
    names, births, nationalities, roles = wikidata
    items = {}
    for item, name in names:
        items.setdefault(match_key(name), set()).add(item)

    def values(rows, item):
        return sorted({value for one, value in rows if one == item})

    return {player['player_id']: [{
        'id': item,
        # An unknown date comes back as a placeholder node, not as a year.
        'birth_years': sorted({int(value[:4]) for value in values(births, item) if value[:4].isdigit()}),
        'nationalities': values(nationalities, item),
        'roles': values(roles, item),
    } for item in sorted(items.get(match_key(player['name']), ()))] for player in players}


def import_season(key, season, careers):
    path = DATA / f'{season}.json'
    record = read_json(path, {'season': season, 'profiles': {}, 'shots': {}, 'lineups': {}})
    cost = missing_cost(record)
    if cost:
        credits = credits_remaining(key)
        if credits - cost < RESERVE:
            raise ValueError(f'saldo di {credits} crediti: la stagione {season} può costarne {cost} '
                             f'e ne devono restare {RESERVE}.')

    def fetch(tool, **params):
        return json.loads(request_data(tool, key, **params))['data']

    for stat in ('goals', 'assists'):
        if stat not in record:
            record[stat] = fetch('get_leaders', stat=stat, season=season, min_games=MIN_GAMES, limit=100)['leaders']
            save_json(path, record)
    players = select_players(record['goals'], record['assists'])
    for player in players:
        player_id = player['player_id']
        if player_id not in record['profiles']:
            if player_id not in careers:
                careers[player_id] = fetch('get_player', player_id=player_id)['seasons']
            record['profiles'][player_id] = [row for row in careers[player_id] if row['season'] == season]
            save_json(path, record)
        if player_id not in record['shots']:
            shot_map = fetch('get_shot_map', player=player_id, season=season)
            fields = ('game_id', 'team_id', 'outcome', 'body_part', 'penalty')
            record['shots'][player_id] = [{field: shot[field] for field in fields} for shot in shot_map['shots']]
            # Shots the map cannot list: kept because asking again is paid.
            record.setdefault('unlocated', {})[player_id] = shot_map.get('unlocated_shots') or 0
            save_json(path, record)
    while True:
        game_id = next_lineup(record, players)
        if game_id is None:
            break
        try:
            answer = request_data('get_lineups', key, game_id=game_id)
        except ValueError:
            # It does not exist. A broken answer stops the import instead, and is asked for again.
            record['lineups'][game_id] = None
        else:
            match = json.loads(answer)['data']
            record['lineups'][game_id] = {
                'teams': {team['team_id']: team['name'] for team in (match['game']['home'], match['game']['away'])},
                'jerseys': {
                    player['player_id']: player['jersey']
                    for lineup in match.get('lineups') or []
                    for group in ('starting_xi', 'substitutes_used', 'unused_substitutes')
                    for player in lineup.get(group) or []
                    if OVERRIDES['jersey'](player.get('jersey'))
                },
            }
        save_json(path, record)
    # Saved last: a season with no 'wikidata' is unfinished and is not published.
    if 'wikidata' not in record:
        record['wikidata'] = match_wikidata(players, fetch_wikidata())
        save_json(path, record)


def check_overrides(overrides):
    for key, fields in overrides.items():
        if not re.fullmatch(r'[0-9]+(:[0-9]{4}-[0-9]{2})?', key):
            raise ValueError(f'correzione non ammessa: la chiave {key!r} deve essere player_id o player_id:2024-25')
        if not isinstance(fields, dict):
            raise ValueError(f'correzione non ammessa per {key}: {fields!r} non è un oggetto')
        for field, value in fields.items():
            if field not in OVERRIDES or not OVERRIDES[field](value):
                raise ValueError(f'correzione non ammessa per {key}: {field} = {value!r}')


def derive(record, player, season):
    """Facts of one player's season, and why some of them need a person."""
    player_id = player['player_id']
    facts, doubts = {}, {}

    rows = record['profiles'].get(player_id, [])
    fields = ('appearances', 'goals', 'assists', 'yellow_cards', 'red_cards')
    if len(rows) != 1:
        doubts['appearances'] = f'{len(rows)} righe nel profilo per la stagione'
    elif any(type(rows[0].get(field)) is not int for field in fields):
        doubts['appearances'] = 'riga del profilo incompleta'
    else:
        facts.update((field, rows[0][field]) for field in fields)

    shots = record['shots'].get(player_id, [])
    penalties = [shot for shot in shots if shot['penalty']]
    facts['penalties_scored'] = sum(shot['outcome'] == 'goal' for shot in penalties)
    facts['penalties_missed'] = len(penalties) - facts['penalties_scored']
    goals = sum(shot['outcome'] == 'goal' for shot in shots)
    if 'goals' in facts and goals != facts['goals']:
        doubts['penalties_scored'] = f'gol non coincidenti: tiri {goals}, profilo {facts["goals"]}'

    feet = Counter(shot['body_part'] for shot in shots if not shot['penalty'])
    right, left = feet['right_foot'], feet['left_foot']
    total, most = right + left, max(right, left)
    side = 'destro' if right >= left else 'sinistro'
    if total and most * 5 >= total * 3:
        facts['foot'] = 'destro' if side == 'destro' else 'mancino'
    else:
        doubts['foot'] = (f'{100 * most // total}% {side} ({right} destro, {left} sinistro)'
                          if total else 'nessun tiro di piede')

    teams = Counter(shot['team_id'] for shot in shots)
    team_id = teams.most_common(1)[0][0] if teams else None
    name = next((lineup['teams'][team_id] for lineup in record['lineups'].values()
                 if lineup and team_id in lineup['teams']), None)
    if name:
        facts['team'] = {'team_id': team_id, 'name': TEAM_NAMES.get(name, name)}
    else:
        doubts['team'] = 'squadra non trovata'
    jersey = jerseys(record).get(player_id)
    if jersey:
        facts['jersey'] = jersey
    else:
        doubts['jersey'] = 'numero non trovato nelle formazioni'

    namesakes = [one for one in record['wikidata'].get(player_id, [])
                 if any(16 <= season - year <= 45 for year in one['birth_years'])]
    position = player.get('position') or 'ruolo ignoto'
    if len(namesakes) != 1:
        reason = f'{len(namesakes)} omonimi su Wikidata' if namesakes else 'nessun calciatore su Wikidata'
        doubts.update(birth_year=reason, nationality=reason, role=f'{position}; {reason}')
    else:
        found = namesakes[0]
        if len(found['birth_years']) == 1:
            facts['birth_year'] = found['birth_years'][0]
        else:
            doubts['birth_year'] = ', '.join(map(str, found['birth_years']))
        if len(found['nationalities']) == 1:
            facts['nationality'] = found['nationalities'][0]
        else:
            doubts['nationality'] = ', '.join(found['nationalities']) or 'nessuna nazionale su Wikidata'
        roles = {role.casefold() for role in found['roles']}
        if 'Forward' in position and roles and roles <= STRIKER_ROLES:
            facts['role'] = 'attaccante'
        else:
            doubts['role'] = f'{position}; Wikidata: {", ".join(found["roles"]) or "nessun ruolo"}'
    return facts, doubts


def build(records, overrides):
    """Return the complete challenges, the names to suggest and the open doubts."""
    names = {}
    for season in sorted(records):
        for row in records[season]['goals'] + records[season]['assists']:
            names[row['player_id']] = row['name']
    # One name per player, so that the answer is always among the suggestions.
    for key in sorted(overrides):
        player_id = key.split(':')[0]
        if player_id in names and 'name' in overrides[key]:
            names[player_id] = overrides[key]['name']
    names = {player_id: plain_letters(name) for player_id, name in names.items()}

    challenges, review = {}, {}
    for season, record in sorted(records.items()):
        label = f'{season}-{(season + 1) % 100:02d}'
        for player in select_players(record['goals'], record['assists']):
            player_id = player['player_id']
            key = f'{player_id}:{label}'
            facts, doubts = derive(record, player, season)
            for field, value in {**overrides.get(player_id, {}), **overrides.get(key, {})}.items():
                facts[field] = value
                doubts.pop(field, None)
            if doubts:
                review[key] = {'name': names[player_id], **doubts}
                continue
            bonus = (3 * facts['goals'] + facts['assists'] - 0.5 * facts['yellow_cards']
                     - facts['red_cards'] - 3 * facts['penalties_missed'])
            # Not round(), which makes 0.72 of 14.5 / 20: a person with a calculator reads 0.725.
            average = (Decimal(bonus) / facts['appearances']).quantize(Decimal('0.01'), ROUND_HALF_UP)
            age = season - facts.pop('birth_year')
            challenges[key] = {
                **facts, 'player_id': player_id, 'name': names[player_id], 'season': label, 'age': age,
                'bonus': int(bonus) if bonus == int(bonus) else bonus,
                'bonus_per_game': float(average),
            }
    return challenges, sorted(set(names.values()), key=lambda name: (without_accents(name), name)), review


def fill_calendar(calendar, challenges, today):
    rng = Random(today.toordinal())
    for offset in range(-7, 9):
        day = today + timedelta(days=offset)
        if day.isoformat() in calendar:
            continue
        nearby = {key.split(':')[0] for other, key in calendar.items()
                  if abs((date.fromisoformat(other) - day).days) < 14}
        used = set(calendar.values())
        options = [key for key in sorted(challenges) if key not in used and key.split(':')[0] not in nearby]
        if options:
            calendar[day.isoformat()] = rng.choice(options)
        else:
            print(f'{day}: nessuna sfida adatta, la data resta vuota.')
    unassigned = len(set(challenges) - set(calendar.values()))
    if unassigned < 30:
        print(f'::warning::Identikit: restano {unassigned} sfide da assegnare.')


def publish(today, overrides):
    """Save the published files and return the days, from today on, with no challenge to play."""
    records = {int(path.stem): read_json(path, None) for path in DATA.glob('*.json')}
    records = {season: record for season, record in records.items() if 'wikidata' in record}
    challenges, names, review = build(records, overrides)
    calendar = read_json(PUBLIC / 'calendar.json', {})
    fill_calendar(calendar, challenges, today)
    for name, content in (('challenges', challenges), ('names', names), ('review', review), ('calendar', calendar)):
        save_json(PUBLIC / f'{name}.json', content)
    print(f'{len(challenges)} sfide complete, {len(review)} con dubbi in review.json.')
    days = [(today + timedelta(days=offset)).isoformat() for offset in range(9)]
    return [day for day in days if calendar.get(day) not in challenges]


def main():
    parser = argparse.ArgumentParser(description='Prepara le sfide di Identikit e completa il calendario.')
    parser.add_argument('--seasons', type=int, nargs='+', default=[],
                        help='Stagioni da importare con StrikerAPI, con l’anno d’inizio (2024 per 2024-25)')
    parser.add_argument('--key-file', type=Path, help='File privato contenente la chiave StrikerAPI')
    args = parser.parse_args()
    today = datetime.now(ZoneInfo('Europe/Rome')).date()
    for season in args.seasons:
        if season < FIRST_SEASON or today < date(season + 1, 7, 1):
            parser.error(f'stagione {season} non ammessa: dal {FIRST_SEASON} in poi e solo se conclusa')
    key = read_key(parser, args.key_file) if args.seasons else None

    try:
        overrides = read_json(PUBLIC / 'overrides.json', {})
        check_overrides(overrides)
        # Every season of the players already asked for: a profile is paid for once.
        careers = {}
        try:
            for season in args.seasons:
                import_season(key, season, careers)
        finally:
            # Also when the import stops: the seasons already finished are paid for.
            empty = publish(today, overrides)
        if empty:
            raise ValueError(f'nessuna sfida per {", ".join(empty)}')
    except (AttributeError, KeyError, TypeError, ValueError, RuntimeError, OSError) as error:
        parser.exit(1, f'Importazione calciatori fallita: {error}\n')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
