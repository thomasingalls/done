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
    return {'mode':d['mode'], 'stagesMsFromEnterDispatch':stages, 'ownedQueueDuringCard':overlaps,
            'keydownMs':next(round(x[0]-origin,2) for x in inp if x[1:3]==['keydown','Enter'] and x[3]),
            'journalMs':[round(x[0]-origin,2) for x in d['page']['rows'] if x[1]=='journalled' and x[0]>=origin],
            'domMs':round(shown-origin,2), 'frameMs':next((round(x[0]-origin,2) for x in inp if x[1]=='card-frame'),None),
            'composeStates':[ [round(t-origin,2),*v] for t,k,*v in inp if k=='compose'],
            'nextKey':[[round(t-origin,2),*v] for t,k,*v in inp if k=='keydown' and v[0]=='z'],
            'nextKeyRetained':d['secondKeyValue']=='z','dropped':[d[k]['dropped'] for k in ('owner','page')]}

if __name__ == '__main__':
    print(json.dumps([summarize(Path(p)) for p in sys.argv[1:]],indent=2))
