import unittest
from start_gate import evaluate

def start(t, cmd='create', check=False):
    return [t, 'start', cmd, 0, 0, 0, 1, 0, check]

class StartGate(unittest.TestCase):
    def test_durability(self):
        states = [[0,'sync'],[59_000,'durable'],[63_000,'sync']]
        r = evaluate([start(63_001)], states, 64_000, 100)
        self.assertTrue(r['pass'])
        self.assertEqual(r['starts'][0]['durableAfterBoundMs'], 3_000)
        for t in (61_000, 63_200):
            self.assertFalse(evaluate([start(t)], states, 64_000, 100)['pass'])

    def test_checked_action(self):
        prefix = [[59_000,'hint',False,'prune',True,False],start(60_000,'inspect',True)]
        done = prefix + [[64_000,'recheck','prune',True]]
        self.assertTrue(evaluate(done+[start(64_001,'prune')], [[0,'']], 65_000, 100)['pass'])
        for rows in (prefix+[start(61_000,'prune')], done+[start(65_000,'prune')], done):
            self.assertFalse(evaluate(rows, [[0,'']], 65_000, 100)['pass'])

    def test_no_second_minute(self):
        scheduled = [10,'sched',10,60_010,False,True,0,0,'create',1]
        self.assertFalse(evaluate([start(0,'inspect'),scheduled], [[0,'']], 61_000, 100)['pass'])
