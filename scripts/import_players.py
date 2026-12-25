import argparse
import csv
import gzip
import re
import unicodedata
from collections import Counter, defaultdict
from datetime import date, datetime, timedelta
from decimal import ROUND_HALF_UP, Decimal
from operator import itemgetter
from pathlib import Path
from random import Random
from zoneinfo import ZoneInfo

if __package__:
    from scripts.import_matches import read_json, save_json
else:
    from import_matches import read_json, save_json


REPO = Path(__file__).resolve().parents[1]
DATA = REPO / 'data' / 'transfermarkt'
PUBLIC = REPO / 'src' / 'players'
# The first season with the shirt numbers.
FIRST_SEASON = 2013
SEASON_GAMES = 380
PLAYERS_PER_SEASON = 20
MIN_GAMES = 20
ROLES = {'Defender': 'difensore', 'Midfield': 'centrocampista', 'Attack': 'attaccante'}
FEET = {'right': 'destro', 'left': 'mancino', 'both': 'ambidestro'}
# Transfermarkt also gives an assist to who wins the penalty or the free kick and to who takes the shot of a rebound.
NOT_ASSISTS = {'Penalty: Fouled player', 'Handball by', 'Fouled player', 'Shot on goal'}
# Transfermarkt club: StrikerAPI's team_id, which the shirt colours go by, and the name to show.
TEAMS = {
    '5': ('103', 'Milan'), '12': ('104', 'Roma'), '46': ('110', 'Inter'), '130': ('115', 'Parma'),
    '252': ('3263', 'Genoa'), '276': ('119', 'Hellas Verona'), '380': ('3240', 'Salernitana'),
    '398': ('112', 'Lazio'), '410': ('118', 'Udinese'), '416': ('239', 'Torino'), '430': ('109', 'Fiorentina'),
    '458': ('2923', 'Palermo'), '506': ('111', 'Juventus'), '607': ('17530', 'Venezia'), '749': ('2574', 'Empoli'),
    '800': ('105', 'Atalanta'), '862': ('238', 'Chievo Verona'), '1005': ('113', 'Lecce'),
    '1025': ('107', 'Bologna'), '1038': ('2734', 'Sampdoria'), '1047': ('2572', 'Como'), '1210': ('2926', 'Livorno'),
    '1390': ('2925', 'Cagliari'), '1429': ('3337', 'Cesena'), '1627': ('3258', 'Catania'),
    '2239': ('4050', 'Cremonese'), '2722': ('3958', 'SPAL'), '2919': ('4007', 'Monza'), '2921': ('3290', 'Pescara'),
    '3522': ('4056', 'Spezia'), '4083': ('3173', 'Crotone'), '4102': ('11126', 'Carpi'),
    '4171': ('4059', 'Benevento'), '4172': ('3956', 'Pisa'), '6195': ('114', 'Napoli'), '6574': ('3997', 'Sassuolo'),
    '8970': ('4057', 'Frosinone'), '19': ('108', 'Brescia'),
}
COUNTRIES = {
    'Angola': 'Angola', 'Argentina': 'Argentina', 'Armenia': 'Armenia', 'Austria': 'Austria', 'Belgium': 'Belgio',
    'Bosnia-Herzegovina': 'Bosnia ed Erzegovina', 'Brazil': 'Brasile', 'Colombia': 'Colombia',
    "Cote d'Ivoire": "Costa d'Avorio", 'Croatia': 'Croazia', 'Czech Republic': 'Repubblica Ceca',
    'Denmark': 'Danimarca', 'Egypt': 'Egitto', 'England': 'Inghilterra', 'Finland': 'Finlandia', 'France': 'Francia',
    'Georgia': 'Georgia', 'Germany': 'Germania', 'Greece': 'Grecia', 'Guinea-Bissau': 'Guinea-Bissau',
    'Iceland': 'Islanda', 'Italy': 'Italia', 'Montenegro': 'Montenegro', 'Netherlands': 'Paesi Bassi',
    'Nigeria': 'Nigeria', 'Paraguay': 'Paraguay', 'Peru': 'Perù', 'Poland': 'Polonia', 'Portugal': 'Portogallo',
    'Scotland': 'Scozia', 'Senegal': 'Senegal', 'Serbia': 'Serbia', 'Slovakia': 'Slovacchia', 'Slovenia': 'Slovenia',
    'Spain': 'Spagna', 'Switzerland': 'Svizzera', 'Türkiye': 'Turchia', 'Ukraine': 'Ucraina',
    'United States': 'Stati Uniti',
}
PLAIN_LETTERS = str.maketrans({
    'ø': 'o', 'Ø': 'O', 'đ': 'd', 'Đ': 'D', 'ð': 'd', 'Ð': 'D', 'ł': 'l', 'Ł': 'L', 'ı': 'i',
    'æ': 'ae', 'Æ': 'Ae', 'œ': 'oe', 'Œ': 'Oe', 'þ': 'th', 'Þ': 'Th', 'ß': 'ss', 'ẞ': 'Ss',
    # An invisible mark at the end of a name.
    '\u200e': '',
})
NUMBERS = ('appearances', 'starts', 'goals', 'penalties_scored', 'assists', 'yellow_cards', 'red_cards')
OVERRIDES = {
    'name': lambda value: isinstance(value, str) and bool(value.strip()),
    'role': lambda value: value in ROLES.values(),
    'foot': lambda value: value in FEET.values(),
    'nationality': lambda value: isinstance(value, str) and bool(value.strip()),
    'birth_year': lambda value: type(value) is int and 1900 < value < 2100,
    'jersey': lambda value: isinstance(value, str) and bool(re.fullmatch(r'[0-9]{1,3}', value)),
    **dict.fromkeys(NUMBERS, lambda value: type(value) is int and value >= 0),
}


def plain_letters(name):
    return unicodedata.normalize('NFC', name).translate(PLAIN_LETTERS)


def without_accents(name):
    decomposed = unicodedata.normalize('NFD', plain_letters(name))
    return ''.join(char for char in decomposed if not unicodedata.combining(char)).casefold()


def read_table(name, *columns):
    with gzip.open(DATA / f'{name}.csv.gz', 'rt', encoding='utf-8', newline='') as file:
        rows = csv.reader(file)
        header = next(rows)
        missing = set(columns) - set(header)
        if missing:
            raise ValueError(f'{name}.csv.gz non ha le colonne {", ".join(sorted(missing))}')
        yield from map(itemgetter(*map(header.index, columns)), rows)


def read_seasons():
    """The finished Serie A seasons: {season: {player_id: everything counted from the games}}."""
    games = {game_id: int(season) for game_id, competition, season in read_table('games', 'game_id', 'competition_id', 'season')
             if competition == 'IT1' and int(season) >= FIRST_SEASON}
    for season, count in sorted(Counter(games.values()).items()):
        if count != SEASON_GAMES:
            print(f'Stagione {season}: {count} partite su {SEASON_GAMES}, resta fuori.')
            games = {game_id: one for game_id, one in games.items() if one != season}

    seasons = {season: defaultdict(lambda: {'numbers': Counter(), 'clubs': Counter(), 'jerseys': Counter()})
               for season in sorted(set(games.values()))}
    for game_id, player_id, club, yellow, red, goals, assists in read_table(
            'appearances', 'game_id', 'player_id', 'player_club_id', 'yellow_cards', 'red_cards', 'goals', 'assists'):
        if game_id not in games:
            continue
        player = seasons[games[game_id]][player_id]
        player['clubs'][club] += 1
        # Two yellows are a sending-off, which Transfermarkt does not count among the reds.
        sent_off = yellow == '2'
        player['numbers'].update(appearances=1, goals=int(goals), yellow_cards=0 if sent_off else int(yellow),
                                 red_cards=int(red) + sent_off)
    for game_id, player_id, kind, jersey in read_table('game_lineups', 'game_id', 'player_id', 'type', 'number'):
        if game_id in games:
            player = seasons[games[game_id]][player_id]
            player['numbers']['starts'] += kind == 'starting_lineup'
            if jersey.isdigit():
                player['jerseys'][jersey] += 1
    for game_id, kind, player_id, text, sub, passer in read_table(
            'game_events', 'game_id', 'type', 'player_id', 'description', 'player_in_id', 'player_assist_id'):
        if game_id not in games:
            continue
        season = seasons[games[game_id]]
        if kind == 'Substitutions':
            season[sub]['numbers']['entered'] += 1
        # For example «, Penalty, 4. Goal of the Season Assist: , Pass, 2. Assist of the Season».
        elif kind == 'Goals' and not text.startswith(', Own-goal'):
            season[player_id]['numbers'].update(goal_events=1, penalties_scored=int(text.startswith(', Penalty,')))
            how = text.partition('Assist:')[2].strip(' ,').split(',')[0].strip()
            if passer and how not in NOT_ASSISTS:
                season[passer]['numbers']['assists'] += 1
    return seasons


def read_people():
    columns = ('player_id', 'name', 'date_of_birth', 'country_of_citizenship', 'position', 'foot')
    return {row[0]: dict(zip(columns[1:], row[1:])) for row in read_table('players', *columns)}


def select_players(season, people, count):
    """The best by bonus per game, among who played enough and for one club."""
    eligible = [player_id for player_id, player in season.items()
                if player['numbers']['appearances'] >= MIN_GAMES and len(player['clubs']) == 1
                and player_id in people and people[player_id]['position'] != 'Goalkeeper']

    def rank(player_id):
        numbers = season[player_id]['numbers']
        return -(3 * numbers['goals'] + numbers['assists']) / numbers['appearances'], int(player_id)

    return sorted(eligible, key=rank)[:count]


def check_overrides(overrides):
    for key, fields in overrides.items():
        if not re.fullmatch(r'[0-9]+(:[0-9]{4}-[0-9]{2})?', key):
            raise ValueError(f'correzione non ammessa: la chiave {key!r} deve essere player_id o player_id:2024-25')
        if not isinstance(fields, dict):
            raise ValueError(f'correzione non ammessa per {key}: {fields!r} non è un oggetto')
        for field, value in fields.items():
            if field not in OVERRIDES or not OVERRIDES[field](value):
                raise ValueError(f'correzione non ammessa per {key}: {field} = {value!r}')


def derive(player, person):
    """Facts of one player's season, and why some of them need a person."""
    numbers = player['numbers']
    facts = {field: numbers[field] for field in NUMBERS}
    doubts = {}
    # Each number is counted twice, from two tables: a hole in one of them shows.
    if numbers['starts'] != numbers['appearances'] - numbers['entered']:
        doubts['starts'] = (f'{numbers["starts"]} volte titolare, ma {numbers["appearances"]} presenze '
                            f'e {numbers["entered"]} ingressi')
    if numbers['goals'] != numbers['goal_events']:
        doubts['goals'] = f'gol non coincidenti: presenze {numbers["goals"]}, eventi {numbers["goal_events"]}'

    club = next(iter(player['clubs']))
    if club in TEAMS:
        facts['team'] = dict(zip(('team_id', 'name'), TEAMS[club]))
    else:
        doubts['team'] = f'squadra {club} da aggiungere a TEAMS'
    if player['jerseys']:
        facts['jersey'] = player['jerseys'].most_common(1)[0][0]
    else:
        doubts['jersey'] = 'numero non trovato nelle formazioni'
    if person['date_of_birth']:
        facts['birth_year'] = int(person['date_of_birth'][:4])
    else:
        doubts['birth_year'] = 'data di nascita mancante'
    for field, column, known in (('role', 'position', ROLES), ('foot', 'foot', FEET),
                                 ('nationality', 'country_of_citizenship', COUNTRIES)):
        value = person[column]
        if value in known:
            facts[field] = known[value]
        else:
            doubts[field] = f'valore non previsto: {value}' if value else 'dato mancante'
    return facts, doubts


def build(seasons, people, overrides):
    """Return the complete challenges, the names to suggest and the open doubts."""
    # One name per player, whichever season the correction is written for.
    fixed_names = {key.split(':')[0]: fields['name'] for key, fields in sorted(overrides.items()) if 'name' in fields}

    def name_of(player_id):
        return plain_letters(fixed_names.get(player_id, people[player_id]['name']))

    challenges, review, names = {}, {}, set()
    for season, players in sorted(seasons.items()):
        label = f'{season}-{(season + 1) % 100:02d}'
        # Everyone who played, goalkeepers too: the answers are among them.
        names.update(name_of(player_id) for player_id, player in players.items()
                     if player['numbers']['appearances'] and player_id in people)
        for player_id in select_players(players, people, PLAYERS_PER_SEASON):
            key = f'{player_id}:{label}'
            facts, doubts = derive(players[player_id], people[player_id])
            for field, value in {**overrides.get(player_id, {}), **overrides.get(key, {})}.items():
                facts[field] = value
                doubts.pop(field, None)
            if doubts:
                review[key] = {'name': name_of(player_id), **doubts}
                continue
            bonus = 3 * facts['goals'] + facts['assists'] - 0.5 * facts['yellow_cards'] - facts['red_cards']
            # Not round(), which makes 0.72 of 14.5 / 20: a person with a calculator reads 0.725.
            average = (Decimal(bonus) / facts['appearances']).quantize(Decimal('0.01'), ROUND_HALF_UP)
            age = season - facts['birth_year']
            challenges[key] = {
                **facts, 'player_id': player_id, 'name': name_of(player_id), 'season': label, 'age': age,
                'bonus': int(bonus) if bonus == int(bonus) else bonus,
                'bonus_per_game': float(average),
            }
    # Accents do not count for who types: two names that differ only by those are one, spelled like the answer.
    spellings = {without_accents(name): name
                 for name in [*sorted(names), *(challenge['name'] for challenge in challenges.values())]}
    return challenges, [name for _, name in sorted(spellings.items())], review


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


def rebuild():
    overrides = read_json(PUBLIC / 'overrides.json', {})
    check_overrides(overrides)
    challenges, names, review = build(read_seasons(), read_people(), overrides)
    for name, content in (('challenges', challenges), ('names', names), ('review', review)):
        save_json(PUBLIC / f'{name}.json', content)
    print(f'{len(challenges)} sfide complete, {len(review)} con dubbi in review.json.')


def main():
    parser = argparse.ArgumentParser(description='Completa il calendario di Identikit.')
    parser.add_argument('--rebuild', action='store_true',
                        help='Prima ricostruisce le sfide dai file di Transfermarkt in data/transfermarkt')
    args = parser.parse_args()
    today = datetime.now(ZoneInfo('Europe/Rome')).date()
    try:
        if args.rebuild:
            rebuild()
        challenges = read_json(PUBLIC / 'challenges.json', {})
        calendar = read_json(PUBLIC / 'calendar.json', {})
        fill_calendar(calendar, challenges, today)
        save_json(PUBLIC / 'calendar.json', calendar)
        days = [(today + timedelta(days=offset)).isoformat() for offset in range(9)]
        empty = [day for day in days if calendar.get(day) not in challenges]
        if empty:
            raise ValueError(f'nessuna sfida per {", ".join(empty)}')
    except (AttributeError, KeyError, TypeError, ValueError, OSError, EOFError) as error:
        parser.exit(1, f'Importazione calciatori fallita: {error}\n')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
