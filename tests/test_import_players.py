import csv
import gzip
import json
import unittest
from collections import Counter
from contextlib import redirect_stderr, redirect_stdout
from datetime import date, timedelta
from io import StringIO
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

from scripts import import_players


TODAY = date(2027, 1, 4)
RETEGUI = '554903'
KEY = f'{RETEGUI}:2024-25'
TABLES = {
    'games': ('game_id', 'competition_id', 'season'),
    'appearances': ('game_id', 'player_id', 'player_club_id', 'yellow_cards', 'red_cards', 'goals', 'assists'),
    'game_lineups': ('game_id', 'player_id', 'type', 'number'),
    'game_events': ('game_id', 'type', 'player_id', 'description', 'player_in_id', 'player_assist_id'),
    'players': ('player_id', 'name', 'date_of_birth', 'country_of_citizenship', 'position', 'foot'),
}


def person(**changes):
    return {'name': 'Mateo Retegui', 'date_of_birth': '1999-04-29 00:00:00', 'country_of_citizenship': 'Italy',
            'position': 'Attack', 'foot': 'right', **changes}


def player(clubs=('800',), jerseys=('32',), **changes):
    numbers = {'appearances': 36, 'starts': 32, 'entered': 4, 'goals': 25, 'goal_events': 25, 'penalties_scored': 4,
               'assists': 8, 'yellow_cards': 2, 'red_cards': 0, **changes}
    return {'numbers': Counter(numbers), 'clubs': Counter(clubs), 'jerseys': Counter(jerseys)}


def build(season=None, who=None, overrides=None):
    return import_players.build({2024: {RETEGUI: season or player()}}, {RETEGUI: who or person()}, overrides or {})


class TableTests(unittest.TestCase):
    """What is counted from the files, here with a season of two games."""

    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.data = Path(directory.name)
        patcher = patch.multiple(import_players, DATA=self.data, SEASON_GAMES=2)
        patcher.start()
        self.addCleanup(patcher.stop)
        self.write('games', ('1', 'IT1', '2024'), ('2', 'IT1', '2024'), ('3', 'GB1', '2024'), ('4', 'IT1', '2025'),
                   ('5', 'IT1', '2012'), ('6', 'IT1', '2012'))
        self.write('appearances')
        self.write('game_lineups')
        self.write('game_events')

    def write(self, table, *rows, columns=None):
        with gzip.open(self.data / f'{table}.csv.gz', 'wt', encoding='utf-8', newline='') as file:
            csv.writer(file).writerows([columns or TABLES[table], *rows])

    def read(self):
        output = StringIO()
        with redirect_stdout(output):
            seasons = import_players.read_seasons()
        return seasons, output.getvalue()

    def test_reads_only_whole_seasons_of_serie_a(self):
        self.write('appearances', *[(game, '9', '800', '0', '0', '1', '0') for game in '123456'])
        seasons, output = self.read()
        self.assertEqual(list(seasons), [2024])
        self.assertEqual(seasons[2024]['9']['numbers']['appearances'], 2)
        self.assertEqual(output, 'Stagione 2025: 1 partite su 2, resta fuori.\n')

    def test_two_yellows_are_a_red(self):
        self.write('appearances', ('1', '9', '800', '2', '0', '0', '0'), ('2', '9', '800', '1', '1', '0', '0'))
        numbers = self.read()[0][2024]['9']['numbers']
        self.assertEqual((numbers['yellow_cards'], numbers['red_cards']), (1, 2))

    def test_counts_starts_entries_and_jerseys(self):
        self.write('game_lineups', ('1', '9', 'starting_lineup', '32'), ('2', '9', 'substitutes', '-'),
                   ('2', '8', 'substitutes', '7'))
        self.write('game_events', ('2', 'Substitutions', '7', ', Tactical', '9', ''))
        season = self.read()[0][2024]
        self.assertEqual((season['9']['numbers']['starts'], season['9']['numbers']['entered']), (1, 1))
        self.assertEqual(season['9']['jerseys'], {'32': 1})
        self.assertEqual(season['8']['numbers']['starts'], 0)

    def test_counts_goals_penalties_and_assists(self):
        cases = (
            (', Penalty, 4. Goal of the Season', '', (1, 1, 0)),
            (', Penalty, 4. Goal of the Season Assist: , Penalty: Fouled player, 1. Assist of the Season', '8', (1, 1, 0)),
            (', Penalty rebound, 5. Goal of the Season Assist: , Shot on goal, 1. Assist of the Season', '8', (1, 0, 0)),
            (', Left-footed shot, 1. Goal of the Season Assist: , Pass, 2. Assist of the Season', '8', (1, 0, 1)),
            (', 2. Goal of the Season Assist: , 3. Assist of the Season', '8', (1, 0, 1)),
            (', Direct free kick, 1. Goal of the Season Assist: , Fouled player, 1. Assist of the Season', '8', (1, 0, 0)),
            (', Penalty, 1. Goal of the Season Assist: , Handball by, 1. Assist of the Season', '8', (1, 1, 0)),
            (', Own-goal Assist: , Cross, 1. Assist of the Season', '8', (0, 0, 0)),
        )
        for text, passer, expected in cases:
            with self.subTest(text=text):
                self.write('game_events', ('1', 'Goals', '9', text, '', passer))
                season = self.read()[0][2024]
                scorer = season['9']['numbers']
                self.assertEqual((scorer['goal_events'], scorer['penalties_scored'], season['8']['numbers']['assists']),
                                 expected)

    def test_says_which_column_is_gone(self):
        self.write('appearances', columns=('game_id', 'player_id'))
        with self.assertRaisesRegex(ValueError, 'appearances.csv.gz non ha le colonne assists, goals'):
            self.read()


class RuleTests(unittest.TestCase):
    def test_ranks_by_bonus_per_game(self):
        season = {
            '1': player(appearances=20, goals=10, assists=10), '2': player(appearances=38, goals=30, assists=0),
            '3': player(clubs=('800', '416'), goals=40), '4': player(appearances=19, goals=18),
            '5': player(goals=30), '6': player(goals=0, assists=9), '7': player(goals=40),
        }
        people = {player_id: person() for player_id in '123456'} | {'5': person(position='Goalkeeper')}
        self.assertEqual(import_players.select_players(season, people, 20), ['2', '1', '6'])
        self.assertEqual(import_players.select_players(season, people, 2), ['2', '1'])

    def test_builds_the_example_of_the_spec(self):
        challenges, names, review = build()
        self.assertEqual(review, {})
        self.assertEqual(names, ['Mateo Retegui'])
        self.assertEqual(challenges, {KEY: {
            'player_id': RETEGUI, 'name': 'Mateo Retegui', 'season': '2024-25', 'role': 'attaccante',
            'appearances': 36, 'starts': 32, 'goals': 25, 'penalties_scored': 4, 'assists': 8,
            'yellow_cards': 2, 'red_cards': 0, 'bonus': 82, 'bonus_per_game': 2.28, 'foot': 'destro',
            'age': 25, 'birth_year': 1999, 'nationality': 'Italia', 'jersey': '32',
            'team': {'team_id': '105', 'name': 'Atalanta'},
        }})

    def test_lists_everyone_who_played(self):
        seasons = {
            2023: {'6': player(appearances=1)},
            2024: {'1': player(), '2': player(appearances=1), '3': player(clubs=('800', '416')),
                   '4': player(appearances=0), '5': player()},
        }
        people = {'1': person(), '2': person(name='Mike Maignan', position='Goalkeeper'),
                  '3': person(name='Ángel Di María'), '4': person(name='Mai Entrato'), '6': person(name='Kaká')}
        challenges, names, _ = import_players.build(seasons, people, {})
        self.assertEqual(list(challenges), ['1:2024-25'])
        self.assertEqual(names, ['Ángel Di María', 'Kaká', 'Mateo Retegui', 'Mike Maignan'])

    def test_two_names_an_accent_apart_are_one_choice(self):
        season = {'1': player(), '2': player(appearances=1)}
        for answer, other in (('Éderson', 'Ederson'), ('Ederson', 'Éderson')):
            with self.subTest(answer=answer):
                people = {'1': person(name=answer), '2': person(name=other)}
                self.assertEqual(import_players.build({2024: season}, people, {})[1], [answer])

    def test_half_points(self):
        season = player(goals=15, goal_events=15, assists=0, yellow_cards=3, red_cards=1)
        self.assertEqual(build(season)[0][KEY]['bonus'], 42.5)

    def test_rounds_the_average_like_a_person(self):
        season = player(appearances=20, starts=16, goals=5, goal_events=5, assists=0, yellow_cards=1)
        challenge = build(season)[0][KEY]
        self.assertEqual((challenge['bonus'], challenge['bonus_per_game']), (14.5, 0.73))

    def test_takes_the_jersey_worn_most(self):
        self.assertEqual(build(player(jerseys=('20', '24', '24')))[0][KEY]['jersey'], '24')

    def test_leaves_doubts_empty_and_says_why(self):
        cases = [
            ('starts', dict(season=player(starts=31)), '31 volte titolare, ma 36 presenze e 4 ingressi'),
            ('goals', dict(season=player(goal_events=24)), 'presenze 25, eventi 24'),
            ('team', dict(season=player(clubs=('1',))), 'squadra 1 da aggiungere'),
            ('jersey', dict(season=player(jerseys=())), 'non trovato'),
            ('birth_year', dict(who=person(date_of_birth='')), 'mancante'),
            ('role', dict(who=person(position='Missing')), 'Missing'),
            ('foot', dict(who=person(foot='')), 'mancante'),
            ('nationality', dict(who=person(country_of_citizenship='Atlantis')), 'Atlantis'),
        ]
        for field, changes, reason in cases:
            with self.subTest(field=field):
                challenges, names, review = build(**changes)
                self.assertEqual(challenges, {})
                self.assertEqual(names, ['Mateo Retegui'])
                self.assertEqual(set(review[KEY]), {'name', field})
                self.assertIn(reason, review[KEY][field])

    def test_overrides_close_a_doubt(self):
        season = player(starts=31, jerseys=())
        who = person(date_of_birth='', country_of_citizenship='', foot='')
        overrides = {
            RETEGUI: {'role': 'centrocampista', 'nationality': 'Italia', 'birth_year': 1999,
                      'foot': 'ambidestro', 'jersey': '9', 'name': 'M. Retegui'},
            KEY: {'jersey': '32', 'starts': 32, 'red_cards': 1},
        }
        challenges, names, review = build(season, who, overrides)
        self.assertEqual(review, {})
        self.assertEqual(names, ['M. Retegui'])
        self.assertEqual(
            [challenges[KEY][field] for field in ('name', 'role', 'foot', 'age', 'jersey', 'starts', 'bonus')],
            ['M. Retegui', 'centrocampista', 'ambidestro', 25, '32', 32, 81],
        )
        other_season = {f'{RETEGUI}:2023-24': {'jersey': '32'}}
        self.assertIn('jersey', build(season, who, other_season)[2][KEY])

    def test_a_name_corrected_for_one_season_is_corrected_everywhere(self):
        challenges, names, _ = build(overrides={f'{RETEGUI}:2023-24': {'name': 'M. Retegui'}})
        self.assertEqual((challenges[KEY]['name'], names), ('M. Retegui', ['M. Retegui']))

    def test_rejects_a_wrong_override(self):
        for overrides, reason in (
            ({RETEGUI: {'team': 'Inter'}}, 'team'), ({RETEGUI: {'role': 'portiere'}}, 'role'),
            ({RETEGUI: {'foot': 'sinistro'}}, 'foot'), ({RETEGUI: {'jersey': 32}}, 'jersey'),
            ({RETEGUI: {'birth_year': '1999'}}, 'birth_year'), ({RETEGUI: {'starts': -1}}, 'starts'),
            ({RETEGUI: {'name': ' '}}, 'name'), ({RETEGUI: 'destro'}, 'non è un oggetto'),
            ({f'{RETEGUI}:2024': {'foot': 'destro'}}, 'la chiave'), ({f'{KEY} ': {'foot': 'destro'}}, 'la chiave'),
        ):
            with self.subTest(overrides=overrides):
                with self.assertRaisesRegex(ValueError, f'{reason}.*{RETEGUI}|{RETEGUI}.*{reason}'):
                    import_players.check_overrides(overrides)

    def test_plain_letters(self):
        # The last one ends with a mark that cannot be seen.
        spelled = ['Rasmus Højlund', 'Rafael Leão', 'Ángel Łukasz Æß', 'Zoe', 'Mateo Retegui', 'Nemanja Vidic\u200e']
        season = {str(number): player() for number in range(len(spelled))}
        people = {str(number): person(name=name) for number, name in enumerate(spelled)}
        self.assertEqual(import_players.build({2024: season}, people, {})[1],
                         ['Ángel Lukasz Aess', 'Mateo Retegui', 'Nemanja Vidic', 'Rafael Leão', 'Rasmus Hojlund', 'Zoe'])

    def test_fills_the_calendar(self):
        challenges = {f'{player}:{season}': {} for player in range(14) for season in ('2023-24', '2024-25')}
        calendar = {'2027-01-01': '0:2023-24'}
        output = StringIO()
        with redirect_stdout(output):
            import_players.fill_calendar(calendar, challenges, TODAY)
        window = {(TODAY + timedelta(days=offset)).isoformat() for offset in range(-7, 9)}
        self.assertEqual(set(calendar), window)
        self.assertEqual(calendar['2027-01-01'], '0:2023-24')
        self.assertEqual(len(set(calendar.values())), 16)
        for day, key in calendar.items():
            for other, other_key in calendar.items():
                if day != other and key.split(':')[0] == other_key.split(':')[0]:
                    self.assertGreaterEqual(abs((date.fromisoformat(day) - date.fromisoformat(other)).days), 14)
        self.assertIn('\n::warning::', '\n' + output.getvalue())

    def test_leaves_a_date_empty_and_says_so(self):
        calendar = {}
        output = StringIO()
        with redirect_stdout(output):
            import_players.fill_calendar(calendar, {'1:2023-24': {}, '1:2024-25': {}}, TODAY)
        self.assertEqual(len(calendar), 2)
        days = sorted(map(date.fromisoformat, calendar))
        self.assertGreaterEqual((days[1] - days[0]).days, 14)
        self.assertIn((TODAY + timedelta(days=1)).isoformat(), output.getvalue())


class CommandTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.public = Path(directory.name) / 'public'
        self.public.mkdir()
        patcher = patch.multiple(import_players, DATA=Path(directory.name) / 'data', PUBLIC=self.public)
        patcher.start()
        self.addCleanup(patcher.stop)

    def run_command(self, *arguments):
        output, errors = StringIO(), StringIO()
        with patch('sys.argv', ['import_players.py', *arguments]), redirect_stdout(output), redirect_stderr(errors), \
                patch.object(import_players, 'datetime') as clock:
            clock.now.return_value.date.return_value = TODAY
            try:
                code = import_players.main()
            except SystemExit as stop:
                code = stop.code
        return code, output.getvalue() + errors.getvalue()

    def read(self, name):
        return json.loads((self.public / name).read_bytes())

    def write(self, name, content):
        (self.public / name).write_text(json.dumps(content))

    def rebuild(self, count):
        """As many footballers, each with a complete challenge."""
        ids = [str(number) for number in range(count)]
        with patch.object(import_players, 'read_seasons', return_value={2024: {one: player() for one in ids}}), \
                patch.object(import_players, 'read_people', return_value={one: person(name=f'N {one}') for one in ids}):
            return self.run_command('--rebuild')

    def test_rebuilds_the_files_and_fills_the_calendar(self):
        code, output = self.rebuild(16)
        self.assertEqual(code, 0)
        self.assertIn('16 sfide complete, 0 con dubbi', output)
        self.assertEqual(len(self.read('names.json')), 16)
        self.assertEqual(self.read('review.json'), {})
        self.assertEqual(set(self.read('calendar.json').values()), set(self.read('challenges.json')))

    def test_the_weekly_run_needs_only_the_saved_challenges(self):
        self.rebuild(16)
        saved = (self.public / 'challenges.json').read_bytes()
        (self.public / 'calendar.json').unlink()
        with patch.object(import_players, 'read_table', side_effect=AssertionError('non doveva servire')):
            code, _ = self.run_command()
        self.assertEqual(code, 0)
        self.assertEqual(len(self.read('calendar.json')), 16)
        self.assertEqual((self.public / 'challenges.json').read_bytes(), saved)

    def test_a_rebuild_without_the_files_changes_nothing(self):
        self.write('challenges.json', {KEY: {}})
        code, output = self.run_command('--rebuild')
        self.assertEqual(code, 1)
        self.assertIn('Importazione calciatori fallita: ', output)
        self.assertEqual(self.read('challenges.json'), {KEY: {}})
        self.assertFalse((self.public / 'calendar.json').exists())

    def test_stops_on_a_wrong_override(self):
        self.write('overrides.json', {RETEGUI: {'role': 'portiere'}})
        code, output = self.rebuild(16)
        self.assertEqual(code, 1)
        self.assertIn("role = 'portiere'", output)
        self.assertFalse((self.public / 'challenges.json').exists())

    def test_fails_when_a_day_from_today_on_has_no_challenge(self):
        gone = 'sparita:2023-24'
        for challenges, calendar, empty in (
            (16, {}, None),
            (14, {}, '2027-01-11, 2027-01-12'),
            (16, {'2027-01-03': gone}, None),
            (16, {'2027-01-04': gone, '2027-01-12': gone}, '2027-01-04, 2027-01-12'),
        ):
            with self.subTest(challenges=challenges, calendar=calendar):
                self.write('challenges.json', {f'{number}:2024-25': {} for number in range(challenges)})
                self.write('calendar.json', calendar)
                code, output = self.run_command()
                self.assertEqual(code, 1 if empty else 0)
                if empty:
                    self.assertIn(f'Importazione calciatori fallita: nessuna sfida per {empty}\n', output)
                self.assertEqual(len(self.read('calendar.json')), challenges)


if __name__ == '__main__':
    unittest.main()
