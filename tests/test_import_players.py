import json
import unittest
from contextlib import redirect_stderr, redirect_stdout
from datetime import date, timedelta
from io import StringIO
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

from scripts import import_players


TODAY = date(2027, 1, 4)
RETEGUI = '268703'
KEY = f'{RETEGUI}:2024-25'
FIXES = {RETEGUI: {'foot': 'destro', 'nationality': 'Italia'}}


def row(player_id, value, games=36, name=None, team='ATA', position='Center Left Forward'):
    return {'player_id': player_id, 'name': name or f'Nome {player_id}', 'position': position,
            'team': team, 'games': games, 'value': value}


def profile(**changes):
    return {'season': 2024, 'appearances': 36, 'goals': 25, 'assists': 8,
            'yellow_cards': 2, 'red_cards': 0, **changes}


def shot(body_part, outcome='saved', penalty=False, game_id='712483'):
    return {'game_id': game_id, 'team_id': '105', 'outcome': outcome, 'body_part': body_part, 'penalty': penalty}


def retegui_shots():
    return [
        *[shot('right_foot', 'goal')] * 6, *[shot('right_foot')] * 30,
        *[shot('left_foot', 'goal')] * 10, *[shot('left_foot')] * 18,
        *[shot('header', 'goal')] * 5,
        *[shot('right_foot', 'goal', True)] * 4, shot('right_foot', 'saved', True),
    ]


def candidate(**changes):
    return {'id': 'Q1', 'birth_years': [1999], 'nationalities': ['Argentina', 'Italia'],
            'roles': ['attaccante'], **changes}


def retegui_record(position='Center Left Forward', rows=None, shots=None, wikidata=None, jersey='32'):
    leader = row(RETEGUI, 25, name='Mateo Retegui', position=position)
    return {
        'goals': [leader],
        'assists': [{**leader, 'value': 8}],
        'profiles': {RETEGUI: [profile()] if rows is None else rows},
        'shots': {RETEGUI: retegui_shots() if shots is None else shots},
        'lineups': {'712483': {'teams': {'105': 'Atalanta'}, 'jerseys': {RETEGUI: jersey} if jersey else {}}},
        'wikidata': {RETEGUI: [candidate()] if wikidata is None else wikidata},
    }


def build(record, overrides=FIXES):
    return import_players.build({2024: record}, overrides)


class RuleTests(unittest.TestCase):
    def test_ranks_by_bonus_per_game(self):
        goals = [
            row('1', 10, games=20), row('2', 30, games=38), row('3', 40, team='ATA/TOR'),
            row('4', 18, games=19), row('5', 30, position='Goalkeeper'),
        ]
        assists = [row('1', 10, games=20), row('6', 9)]
        self.assertEqual([player['player_id'] for player in import_players.select_players(goals, assists)],
                         ['2', '1', '6'])
        many = [row(str(number), number) for number in range(1, 31)]
        self.assertEqual(len(import_players.select_players(many, [])), 20)

    def test_builds_the_example_of_the_spec(self):
        challenges, names, review = build(retegui_record())
        self.assertEqual(review, {})
        self.assertEqual(names, ['Mateo Retegui'])
        self.assertEqual(challenges, {KEY: {
            'player_id': RETEGUI, 'name': 'Mateo Retegui', 'season': '2024-25', 'role': 'attaccante',
            'appearances': 36, 'goals': 25, 'penalties_scored': 4, 'penalties_missed': 1, 'assists': 8,
            'yellow_cards': 2, 'red_cards': 0, 'bonus': 79, 'bonus_per_game': 2.19, 'foot': 'destro',
            'age': 25, 'nationality': 'Italia', 'jersey': '32', 'team': {'team_id': '105', 'name': 'Atalanta'},
        }})

    def test_half_points(self):
        record = retegui_record(rows=[profile(goals=15, assists=0, yellow_cards=3)],
                                shots=[*[shot('right_foot', 'goal')] * 15])
        self.assertEqual(build(record)[0][KEY]['bonus'], 43.5)

    def test_leaves_doubts_empty_and_says_why(self):
        cases = [
            ('role', dict(position='Center Left Midfielder'), 'Center Left Midfielder'),
            ('role', dict(wikidata=[candidate(roles=['attaccante', 'mezzala'])]), 'mezzala'),
            ('role', dict(wikidata=[candidate(roles=[])]), 'nessun ruolo'),
            ('foot', {}, '56% destro (36 destro, 28 sinistro)'),
            ('nationality', {}, 'Argentina, Italia'),
            ('nationality', dict(wikidata=[candidate(nationalities=[])]), 'nessuna'),
            ('birth_year', dict(wikidata=[]), 'nessun calciatore'),
            ('birth_year', dict(wikidata=[candidate(), candidate(id='Q2', birth_years=[2001])]), '2 omonimi'),
            ('birth_year', dict(wikidata=[candidate(birth_years=[1999, 2000])]), '1999, 2000'),
            ('jersey', dict(jersey=None), 'non trovato'),
            ('penalties_scored', dict(rows=[profile(goals=26)]), 'tiri 25, profilo 26'),
            ('appearances', dict(rows=[]), '0 righe'),
            ('appearances', dict(rows=[profile(), profile()]), '2 righe'),
        ]
        for field, changes, reason in cases:
            with self.subTest(field=field, changes=changes):
                challenges, names, review = build(retegui_record(**changes), {})
                self.assertEqual(challenges, {})
                self.assertEqual(names, ['Mateo Retegui'])
                self.assertEqual(review[KEY]['name'], 'Mateo Retegui')
                self.assertIn(reason, review[KEY][field])

    def test_ignores_a_namesake_of_an_impossible_age(self):
        record = retegui_record(wikidata=[candidate(), candidate(id='Q2', birth_years=[1950])])
        self.assertEqual(build(record)[0][KEY]['age'], 25)

    def test_overrides_close_a_doubt(self):
        record = retegui_record(position='Center Left Midfielder', wikidata=[], jersey=None)
        overrides = {
            RETEGUI: {'role': 'centrocampista', 'nationality': 'Italia', 'birth_year': 1999,
                      'foot': 'ambidestro', 'jersey': '9', 'name': 'M. Retegui'},
            KEY: {'jersey': '32', 'penalties_scored': 3, 'penalties_missed': 0},
        }
        challenges, names, review = build(record, overrides)
        self.assertEqual(review, {})
        self.assertEqual(names, ['M. Retegui'])
        challenge = challenges[KEY]
        self.assertEqual(
            [challenge[field] for field in ('name', 'role', 'foot', 'age', 'jersey', 'penalties_scored', 'bonus')],
            ['M. Retegui', 'centrocampista', 'ambidestro', 25, '32', 3, 82],
        )
        other_season = {f'{RETEGUI}:2023-24': {'jersey': '32'}}
        self.assertIn('jersey', build(record, other_season)[2][KEY])

    def test_rejects_a_wrong_override(self):
        for field, value in (('team', 'Inter'), ('role', 'portiere'), ('foot', 'sinistro'),
                             ('jersey', 32), ('birth_year', '1999'), ('penalties_missed', -1), ('name', ' ')):
            with self.subTest(field=field):
                with self.assertRaisesRegex(ValueError, f'{RETEGUI}.*{field}'):
                    import_players.check_overrides({RETEGUI: {field: value}})

    def test_plain_letters(self):
        record = retegui_record()
        record['goals'] += [row('2', 9, name='Rasmus Højlund'), row('3', 8, name='Rafael Leão')]
        record['assists'] += [row('4', 7, name='Ángel Łukasz Æß'), row('5', 1, name='Zoe')]
        names = build(record)[1]
        self.assertEqual(names, ['Ángel Lukasz Aess', 'Mateo Retegui', 'Rafael Leão', 'Rasmus Hojlund', 'Zoe'])

    def test_takes_the_name_of_the_latest_season(self):
        older, newer = retegui_record(), retegui_record()
        newer['goals'][0]['name'] = newer['assists'][0]['name'] = 'Mateo Retegui Due'
        challenges, names, _ = import_players.build({2025: newer, 2024: older}, FIXES)
        self.assertEqual(challenges[KEY]['name'], 'Mateo Retegui Due')
        self.assertEqual(names, ['Mateo Retegui Due'])

    def test_reads_wikidata(self):
        cells = import_players.parse_tsv(
            '?i\t?v\n'
            '<http://www.wikidata.org/entity/Q1>\t"Jean-Pierre \\"JP\\" Né"@en\n'
            '<http://www.wikidata.org/entity/Q1>\t"1999-04-29T00:00:00Z"^^<http://www.w3.org/2001/XMLSchema#dateTime>\n'
        )
        self.assertEqual([value for _, value in cells], ['Jean-Pierre "JP" Né', '1999-04-29T00:00:00Z'])
        found = import_players.match_wikidata(
            [{'player_id': '1', 'name': 'Jean Pierre Ne'}],
            ([('Q1', 'Jean-Pierre Né'), ('Q2', 'Altro')], [('Q1', '1999-04-29T00:00:00Z'), ('Q1', '_:b0')],
             [('Q1', 'Italia')], [('Q1', 'punta centrale')]),
        )
        self.assertEqual(found, {'1': [{'id': 'Q1', 'birth_years': [1999], 'nationalities': ['Italia'],
                                        'roles': ['punta centrale']}]})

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
        root = Path(directory.name)
        self.data = root / 'data'
        self.public = root / 'public'
        self.calls = []
        self.credits = 2000
        self.failing = None
        for patcher in (
            patch.multiple(import_players, DATA=self.data, PUBLIC=self.public),
            patch.object(import_players, 'request_data', side_effect=self.api),
            patch.object(import_players, 'credits_remaining', side_effect=lambda key: self.credits),
            patch.object(import_players, 'fetch_wikidata', side_effect=self.wikidata),
            patch.object(import_players, 'read_key', return_value='test-key'),
        ):
            patcher.start()
            self.addCleanup(patcher.stop)

    def api(self, tool, key, **params):
        if tool == self.failing:
            raise RuntimeError(f'StrikerAPI: HTTP 500 per {tool}.')
        self.calls.append(tool)
        if tool == 'get_leaders':
            self.assertEqual((params['season'], params['min_games'], params['limit']), (2024, 20, 100))
            value = 25 if params['stat'] == 'goals' else 8
            data = {'leaders': [row(RETEGUI, value, name='Mateo Retegui'), row('2', 1, name='Due')]}
        elif tool == 'get_player':
            data = {'seasons': [profile(), profile(season=2023)]}
        elif tool == 'get_shot_map':
            self.assertEqual(params['season'], 2024)
            game_id = 'missing' if params['player'] == '2' else '712483'
            data = {'shots': [{**one, 'game_id': game_id} for one in retegui_shots()],
                    'unlocated_shots': None if params['player'] == '2' else 4}
        elif params['game_id'] == 'missing':
            raise ValueError('formazione non disponibile')
        else:
            data = {'game': {'home': {'team_id': '105', 'name': 'Atalanta'},
                             'away': {'team_id': '98', 'name': 'AC Milan'}},
                    'lineups': [{'team_id': '105', 'starting_xi': [], 'unused_substitutes': [],
                                 'substitutes_used': [{'player_id': RETEGUI, 'jersey': '32'}]}]}
        return json.dumps({'data': data}).encode()

    def wikidata(self):
        item = 'http://www.wikidata.org/entity/Q1'
        return ([(item, 'Mateo Retegui')], [(item, '1999-04-29T00:00:00Z')],
                [(item, 'Italia')], [(item, 'attaccante')])

    def run_command(self, *arguments):
        output, errors = StringIO(), StringIO()
        with patch('sys.argv', ['import_players.py', *arguments]), redirect_stdout(output), redirect_stderr(errors):
            try:
                code = import_players.main()
            except SystemExit as stop:
                code = stop.code
        return code, output.getvalue() + errors.getvalue()

    def read(self, name):
        return json.loads((self.public / name).read_bytes())

    def test_a_finished_season_costs_nothing_again(self):
        self.assertEqual(self.run_command('--seasons', '2024')[0], 0)
        self.assertEqual(sorted(self.calls), sorted([
            *['get_leaders'] * 2, *['get_player'] * 2, *['get_shot_map'] * 2, *['get_lineups'] * 2,
        ]))
        record = json.loads((self.data / '2024.json').read_bytes())
        self.assertEqual(record['unlocated'], {RETEGUI: 4, '2': 0})
        self.assertEqual(self.read('challenges.json'), {})
        self.assertIn('jersey', self.read('review.json')['2:2024-25'])
        self.assertEqual(self.read('names.json'), ['Due', 'Mateo Retegui'])
        self.calls.clear()
        self.credits = 0
        self.assertEqual(self.run_command('--seasons', '2024')[0], 0)
        self.assertEqual(self.calls, [])

    def test_resumes_after_an_error(self):
        self.failing = 'get_shot_map'
        code, output = self.run_command('--seasons', '2024')
        self.assertEqual(code, 1)
        self.assertIn('HTTP 500', output)
        self.assertEqual(sorted(self.calls), ['get_leaders', 'get_leaders', 'get_player'])
        self.assertEqual(self.run_command()[0], 0)
        self.assertEqual(self.read('review.json'), {})
        self.calls.clear()
        self.failing = None
        self.assertEqual(self.run_command('--seasons', '2024')[0], 0)
        self.assertEqual(sorted(self.calls),
                         ['get_lineups', 'get_lineups', 'get_player', 'get_shot_map', 'get_shot_map'])

    def test_does_not_start_below_the_reserve(self):
        self.credits = 909
        code, output = self.run_command('--seasons', '2024')
        self.assertEqual(code, 1)
        self.assertIn('500', output)
        self.assertEqual(self.calls, [])
        self.credits = 910
        self.assertEqual(self.run_command('--seasons', '2024')[0], 0)

    def test_rejects_unfinished_seasons(self):
        for season in ('2011', '2999'):
            self.assertEqual(self.run_command('--seasons', season)[0], 2)
        self.assertEqual(self.calls, [])

    def test_stops_on_a_wrong_override_before_spending(self):
        self.public.mkdir()
        (self.public / 'overrides.json').write_text(json.dumps({RETEGUI: {'role': 'portiere'}}))
        code, output = self.run_command('--seasons', '2024')
        self.assertEqual(code, 1)
        self.assertIn('role', output)
        self.assertEqual(self.calls, [])

    def test_without_seasons_needs_no_key_and_no_network(self):
        self.data.mkdir()
        (self.data / '2024.json').write_text(json.dumps(retegui_record()))
        self.public.mkdir()
        (self.public / 'overrides.json').write_text(json.dumps(FIXES))
        refuse = AssertionError('non doveva servire')
        with patch.object(import_players, 'read_key', side_effect=refuse), \
                patch.object(import_players, 'request_data', side_effect=refuse), \
                patch.object(import_players, 'fetch_wikidata', side_effect=refuse), \
                patch.object(import_players, 'urlopen', side_effect=refuse):
            self.assertEqual(self.run_command()[0], 0)
        self.assertEqual(list(self.read('challenges.json')), [KEY])
        self.assertEqual(list(self.read('calendar.json').values()), [KEY])
        self.assertEqual(self.read('names.json'), ['Mateo Retegui'])


if __name__ == '__main__':
    unittest.main()
