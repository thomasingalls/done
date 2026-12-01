"""Summarize one observed Enter and following key without treating fetch/queue overlap as causation."""
import json
import sys
from pathlib import Path


def summarize(path):
    d = json.loads(path.read_bytes())
    client = {r['name']: r['time'] for r in d['client']}
    origin = client['dispatch-enter']
    inp = d['input']
    jobs = {}
    stages = []
    for at, event, *args in d['owner']['rows']:
        if event == 'queue-entry':
            jobs[args[0]] = {'site': args[1], 'entry': at}
        elif event in ('queue-grant', 'operation-end', 'queue-release') and args[0] in jobs:
            jobs[args[0]][event] = at
        elif event not in ('queue-grant', 'operation-end', 'queue-release'):
            stages.append([round(at-origin,2), event, *args])
    shown = next(x[0] for x in inp if x[1]=='card-dom')
    overlaps = [{k:(round(v-origin,2) if isinstance(v,(float,int)) else v) for k,v in j.items()}
                for j in jobs.values() if j.get('queue-grant',float('inf')) <= shown and j.get('queue-release',float('-inf')) >= origin]
    result = {'mode':d['mode'], 'stagesMsFromEnterDispatch':stages, 'ownedQueueDuringCard':overlaps,
            'keydownMs':next(round(x[0]-origin,2) for x in inp if x[1:3]==['keydown','Enter'] and x[3]),
            'journalMs':[round(x[0]-origin,2) for x in d['page']['rows'] if x[1]=='journalled' and x[0]>=origin],
            'domMs':round(shown-origin,2), 'frameMs':next((round(x[0]-origin,2) for x in inp if x[1]=='card-frame'),None),
            'composeStates':[ [round(t-origin,2),*v] for t,k,*v in inp if k=='compose'],
            'nextKey':[[round(t-origin,2),*v] for t,k,*v in inp if k=='keydown' and v[0]=='z'],
            'nextKeyRetained':d['secondKeyValue']=='z' or any(e[1]=='second-card-dom' for e in inp),'dropped':[d[k]['dropped'] for k in ('owner','page')]}

    if 'workerAsset' in d:
        result['workerAsset'] = d['workerAsset']
    if 'aggregates' in d['owner']:
        result['replayAggregates'] = d['owner']['aggregates']
    if 'dispatch-second-enter' in client:
        second = client['dispatch-second-enter']
        shown2 = next(x[0] for x in inp if x[1] == 'second-card-dom')
        dispatches = [x for x in inp if x[1:4] == ['keydown', 'Enter', True]]
        assert len(dispatches) == 2
        result['secondCard'] = {
            'offsetMs': second - origin,
            'trustedKeydownMs': round(dispatches[1][0]-second, 2),
            'journalMs': [round(x[0]-second,2) for x in d['page']['rows'] if x[1]=='journalled' and second<=x[0]<=shown2],
            'domMs': round(shown2-second, 2),
            'frameMs': next((round(x[0]-second,2) for x in inp if x[1]=='second-card-frame'), None),
            'nextKeyRetained': d['secondKeyValue']=='q',
            'activeAtDispatch': [
                {'site': j['site'], 'entryMs': round(j['entry']-second,2),
                 'grantMs': round(j['queue-grant']-second,2), 'releaseMs': round(j['queue-release']-second,2)}
                for j in jobs.values() if j.get('queue-grant',float('inf')) <= second <= j.get('queue-release',float('-inf'))]}
    return result

if __name__ == '__main__':
    print(json.dumps([summarize(Path(p)) for p in sys.argv[1:]],indent=2))
