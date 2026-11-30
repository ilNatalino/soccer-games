import json
import unittest
from datetime import date, timedelta
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import mock_open, patch
from urllib.error import HTTPError

from scripts import import_matches


TODAY = date(2026, 11, 22)
WINDOW = {(TODAY + timedelta(days=offset)).isoformat() for offset in range(-7, 9)}
QUIZ_NAMES = [
    'Giovanni Di Lorenzo', 'Kim Min-Jae', 'Randal Kolo Muani', 'Maicon', 'Cristian Chivu',
    *(f'Nome{number} Cognome{number}' for number in range(6, 12)),
]
STARTERS = [
    {'player_id': f'p{number}', 'name': name, 'jersey': str(number), 'position': None,
     'formation_place': number, 'goals': 0, 'assists': 0}
    for number, name in enumerate(QUIZ_NAMES, 1)
]
SEASON_DATES = {2025: '2026-03-01', 2026: '2026-10-04'}


def game(game_id, season=2026):
    return {
        'game_id': game_id, 'date': SEASON_DATES[season], 'status': 'final',
        'home': {'team_id': 'home', 'name': 'Home', 'score': 0},
        'away': {'team_id': 'away', 'name': 'Away', 'score': 0},
    }


def match(game_id, season=2026, valid=True):
    return {'data': {'game': game(game_id, season), 'lineups': [
        {'team_id': 'home', 'formation': '4-3-3', 'starting_xi': []},
        {'team_id': 'away', 'formation': '4-3-3', 'starting_xi': STARTERS if valid else STARTERS[:-1]},
    ]}}


class CalendarImportTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        root = Path(directory.name)
        self.calendar = root / 'calendar.json'
        self.output = root / 'strikerapi'
        self.output.mkdir()
        self.seasons = root / 'seasons'
        self.overrides = root / 'overrides.json'
        self.review = root / 'review.json'
        self.calendar.write_text('{}')
        for patcher in (
            patch.multiple(import_matches, CALENDAR=self.calendar, OUTPUT=self.output, SEASONS=self.seasons,
                           NAME_OVERRIDES=self.overrides, NAME_REVIEW=self.review, FIRST_CANDIDATE_SEASON=2025),
            patch.object(import_matches, 'choice', side_effect=lambda sides: sides[-1]),
        ):
            patcher.start()
            self.addCleanup(patcher.stop)

    def api(self, seasons, invalid=(), failing=None):
        def request(tool, key, **params):
            if tool == 'list_games':
                self.assertEqual((params['status'], params['limit']), ('final', 50))
                season = params['season']
                ids = seasons.get(season, [])
                return json.dumps({'data': {'games': [game(game_id, season) for game_id in ids]}})
            self.assertEqual(tool, 'get_lineups')
            game_id = params['game_id']
            if game_id == failing:
                raise RuntimeError('StrikerAPI: HTTP 429 per get_lineups.')
            season = next((season for season, ids in seasons.items() if game_id in ids), 2026)
            return json.dumps(match(game_id, season, game_id not in invalid))
        return patch.object(import_matches, 'request_data', side_effect=request)

    def season_calls(self, api):
        return [call.kwargs for call in api.call_args_list if call.args[0] == 'list_games']

    def test_fills_missing_dates_with_local_short_names_and_saved_seasons(self):
        original = {'2026-11-14': '103', '2026-11-15': '101', '2026-11-22': '102'}
        self.calendar.write_text(json.dumps(original))
        (self.output / '2001-12-09.json').write_text(json.dumps(match('101')))
        previous = match('103')
        previous['data']['quiz_side'] = 'away'
        previous['data']['lineups'][1]['starting_xi'] = [{**STARTERS[4], 'short_name': 'C. Chivu'}]
        (self.output / 'game-103.json').write_text(json.dumps(previous))
        self.overrides.write_text(json.dumps({'p3': {'name': 'Kolo Muani', 'team_id': 'away'}}))
        self.review.write_text(json.dumps({
            'p3': {'name': 'Randal Kolo Muani', 'team_id': 'away'},
            'p99': {'name': 'Nome Ancora Da Rivedere', 'team_id': 'other'},
        }))
        past = [str(number) for number in range(201, 213)]
        seasons = {2025: past, 2026: ['103', *(str(number) for number in range(301, 307))]}

        with self.api(seasons, invalid={'203', '207'}) as api:
            import_matches.fill_calendar('key', TODAY)

            result = json.loads(self.calendar.read_bytes())
            self.assertEqual({day: result[day] for day in original}, original)
            self.assertEqual(set(result), WINDOW | {'2026-11-14'})
            self.assertEqual(len(set(result.values())), len(result))
            tools = {call.args[0] for call in api.call_args_list}
            self.assertEqual(tools, {'list_games', 'get_lineups'})
            fetched = [call.kwargs['game_id'] for call in api.call_args_list if call.args[0] == 'get_lineups']
            self.assertNotIn('101', fetched)
            self.assertNotIn('103', fetched)
            self.assertIn('102', fetched)

            calls = sorted(self.season_calls(api), key=lambda call: call['season'])
            self.assertEqual([call['season'] for call in calls], [2025, 2026])
            self.assertIn(calls[0]['offset'], range(0, 331))
            self.assertEqual(calls[1]['offset'], 0)
            saved = json.loads((self.seasons / '2025.json').read_bytes())
            self.assertEqual((saved['season'], saved['offset']), (2025, calls[0]['offset']))
            kept = {fixture['game_id'] for fixture in saved['games']}
            self.assertTrue(saved['rejected'])
            self.assertLessEqual(set(saved['rejected']), {'203', '207'})
            self.assertEqual(kept | set(saved['rejected']), set(past))
            self.assertFalse(kept & set(saved['rejected']))
            for reason in saved['rejected'].values():
                self.assertIn('nessuna formazione valida', reason)
            self.assertFalse((self.seasons / '2026.json').exists())
            self.assertFalse((self.output / 'game-203.json').exists())

            players = json.loads((self.output / 'game-102.json').read_bytes())['data']['lineups'][0]['starting_xi']
            self.assertEqual([player['short_name'] for player in players[:6]],
                             ['Di Lorenzo', 'Min-Jae', 'Kolo Muani', 'Maicon', 'C. Chivu', 'Cognome6'])
            review = json.loads(self.review.read_bytes())
            self.assertEqual(set(review), {'p1', 'p2', 'p99'})
            self.assertEqual(review['p1'], {
                'name': 'Giovanni Di Lorenzo', 'short_name': 'Di Lorenzo', 'team_id': 'away', 'team': 'Away',
                'game_id': '102', 'date': '2026-11-22',
            })

            api.reset_mock()
            import_matches.fill_calendar('key', TODAY)
            api.assert_not_called()
            self.assertEqual(json.loads(self.calendar.read_bytes()), result)

    def test_reuses_a_saved_season_without_calling_the_api(self):
        self.seasons.mkdir()
        fixtures = [{key: value for key, value in game(str(number), 2025).items() if key != 'status'}
                    for number in range(201, 221)]
        (self.seasons / '2025.json').write_text(json.dumps(
            {'season': 2025, 'offset': 120, 'games': fixtures, 'rejected': {}}
        ))

        with self.api({2025: [fixture['game_id'] for fixture in fixtures]}) as api:
            import_matches.fill_calendar('key', TODAY)

            self.assertEqual(set(json.loads(self.calendar.read_bytes())), WINDOW)
            self.assertEqual([call['season'] for call in self.season_calls(api)], [2026])

    def test_keeps_progress_when_the_import_stops_halfway(self):
        ids = [str(number) for number in range(201, 221)]
        with self.api({2025: ids}, failing='203') as api, patch.object(import_matches, 'Random') as random:
            random.return_value.choice.side_effect = lambda options: options[0]
            random.return_value.randrange.return_value = 0
            with self.assertRaisesRegex(RuntimeError, 'HTTP 429'):
                import_matches.fill_calendar('key', TODAY)

            days = sorted(WINDOW)
            self.assertEqual(json.loads(self.calendar.read_bytes()), {days[0]: '201', days[1]: '202'})
            self.assertTrue((self.output / 'game-201.json').exists())
            self.assertTrue((self.output / 'game-202.json').exists())
            saved = json.loads((self.seasons / '2025.json').read_bytes())
            self.assertEqual([fixture['game_id'] for fixture in saved['games']], ids)
            self.assertEqual(saved['rejected'], {})
            self.assertEqual(len(self.season_calls(api)), 1)

    def test_saves_the_assigned_dates_when_candidates_run_out(self):
        with self.api({2025: ['201', '202', '203']}):
            with self.assertRaisesRegex(ValueError, 'partite valide insufficienti'):
                import_matches.fill_calendar('key', TODAY)

        result = json.loads(self.calendar.read_bytes())
        self.assertEqual(set(result), set(sorted(WINDOW)[:3]))
        self.assertEqual(set(result.values()), {'201', '202', '203'})

    def test_local_short_names_and_names_to_review(self):
        cases = [
            ('Diego Milito', 'Milito', False),
            ('Maicon', 'Maicon', False),
            ('Michele Di Gregorio', 'Di Gregorio', True),
            ('Stefan de Vrij', 'de Vrij', True),
            ('Kim Min-Jae', 'Min-Jae', True),
        ]
        for name, short_name, review in cases:
            with self.subTest(name=name):
                self.assertEqual(import_matches.local_short_name(name), short_name)
                self.assertEqual(import_matches.needs_name_review(name), review)

    def test_missing_lineup_is_treated_as_an_invalid_match(self):
        error = HTTPError('https://mcp.strikerapi.com/', 404, 'Not Found', {}, None)
        with patch.object(import_matches, 'urlopen', side_effect=error):
            with self.assertRaisesRegex(ValueError, 'formazione non disponibile'):
                import_matches.fetch_calendar_match('key', '42')

    def test_waits_at_least_a_minute_after_a_rate_limit(self):
        error = HTTPError('https://mcp.strikerapi.com/', 429, 'Too Many Requests', {'Retry-After': '12'}, None)
        response = mock_open(read_data=b'{"data":{"games":[]}}')()
        with patch.object(import_matches, 'urlopen', side_effect=[error, response]) as request:
            with patch.object(import_matches, 'sleep') as sleep:
                self.assertEqual(import_matches.request_data('list_games', 'key', season=2025), b'{"data":{"games":[]}}')
                self.assertEqual(request.call_count, 2)
                sleep.assert_called_once_with(60)

    def test_retries_a_rate_limited_lineup_after_the_requested_wait(self):
        error = HTTPError('https://mcp.strikerapi.com/', 429, 'Too Many Requests', {'Retry-After': '90'}, None)
        response = mock_open(read_data=b'{"data":{}}')()
        with patch.object(import_matches, 'urlopen', side_effect=[error, response]) as request:
            with patch.object(import_matches, 'sleep') as sleep:
                self.assertEqual(import_matches.request_data('get_lineups', 'key', game_id='42'), b'{"data":{}}')
                self.assertEqual(request.call_count, 2)
                sleep.assert_called_once_with(90)

    def test_runs_calendar_import_without_flags(self):
        with patch('sys.argv', ['import_matches.py']), patch.dict('os.environ', {'STRIKERAPI_KEY': 'key'}):
            with patch.object(import_matches, 'datetime') as clock, patch.object(import_matches, 'fill_calendar') as fill:
                clock.now.return_value.date.return_value = TODAY
                self.assertEqual(import_matches.main(), 0)
                fill.assert_called_once_with('key', TODAY)


if __name__ == '__main__':
    unittest.main()
