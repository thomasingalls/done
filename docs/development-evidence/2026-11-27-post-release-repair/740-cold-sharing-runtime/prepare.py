"""Adapt the phase 736 disposable seed and timing driver to the current product modules."""
from pathlib import Path
from tempfile import mkdtemp

here = Path(__file__).resolve().parent
base = here.parent / "736-prune-contention"
lab = Path(mkdtemp(dir=here.parent, prefix=".lab740-"))


def rewrite(text, old, new):
    assert text.count(old) == 1, old
    return text.replace(old, new)


measure = (base / "measure.mjs").read_text()
a = measure.index("  for (const warm of")
b = measure.index("      const dir =", a)
measure = measure[:a] + """  const warm = false, overlap = true;
  for (const first of ['prune', 'latest']) {
    {
      const arm = first + '-first';
""" + measure[b:]
(lab / "measure.mjs").write_text(rewrite(measure, "        overlap,","        overlap, first,"))

container = (base / "container-arm.mjs").read_text()
(lab / "container-arm.mjs").write_text(rewrite(container,"    '--entrypoint',","""    ...['delivery.ts','deliveryVerification.ts','historyCheckpoint.ts','historyLedgerSharing.ts','historyMutationPrefix.ts','publisherTips.ts'].flatMap(name => [
      '--mount', 'type=bind,src='+fileURLToPath(new URL('../../../../account-service/'+name,import.meta.url))+',dst=/app/account-service/'+name+',readonly'
    ]),
    '--entrypoint',"""))

arm = (base / "service-arm.mjs").read_text().replace("import { DatabaseSync }", "import { DatabaseSync, StatementSync }")
arm = rewrite(arm, "const core = new AccountCore", """let connection;
const startupExec = DatabaseSync.prototype.exec;
DatabaseSync.prototype.exec = function(sql) {
  if (this.location() === path || this.location() === dbPath) connection = this;
  return startupExec.call(this, sql);
};
const core = new AccountCore""")
arm = rewrite(arm, "const exchange =", """DatabaseSync.prototype.exec = startupExec;
assert.ok(connection);
const settings = Object.fromEntries(['journal_mode','synchronous','busy_timeout','foreign_keys','page_size','cache_size','mmap_size','wal_autocheckpoint','temp_store'].map(k=>[k,Object.values(connection.prepare('PRAGMA '+k).get())[0]]));
const sqliteVersion = connection.prepare('select sqlite_version() as v').get().v;
const queries = {
  original: "SELECT * FROM delivery_decisions WHERE account_id=? ORDER BY ordinal",
  joined: "SELECT * FROM publisher_decisions WHERE account_id=? AND credential_id=? ORDER BY ordinal",
  servedCut: "SELECT * FROM delivery_decisions WHERE account_id=? AND kind='accepted' AND position>=? ORDER BY position LIMIT ?",
  publishers: "SELECT credential_id FROM publisher_witnesses WHERE account_id=? UNION SELECT credential_id FROM publisher_decisions WHERE account_id=? LIMIT ?",
};
const plans = Object.fromEntries(Object.entries(queries).map(([k,sql])=>[k,connection.prepare('EXPLAIN QUERY PLAN '+sql).all(...Array((sql.match(/\\?/g)||[]).length).fill(1)).map(r=>r.detail)]));
const exchange =""")
arm = rewrite(arm, "  let prune, latest;", """  const sqlStats = {};
  const measured = [];
  for (const [proto, names] of [[DatabaseSync.prototype,['prepare','exec']], [StatementSync.prototype,['all','get','run']]]) {
    for (const name of names) {
      const old = proto[name]; measured.push(()=>{proto[name]=old;});
      proto[name]=function(...args){
        const role=scope.getStore(), start=performance.now();
        try{return old.apply(this,args);}finally{
          if(role){const stat=sqlStats[role]??={calls:0,ms:0};stat.calls++;stat.ms+=performance.now()-start;}
        }
      };
    }
  }
  const cpu = process.cpuUsage();
  let elapsedCpu, prune, latest;""")
arm = rewrite(arm, """    [prune, latest] = await Promise.all([
      time('prune', pruneRequest),
      readRequest ? delay(5).then(() => time('latest', readRequest)) : undefined,
    ]);""", """    const second = config.first === 'prune' ? 'latest' : 'prune';
    const requests={prune:pruneRequest,latest:readRequest};
    const pair = await Promise.all([time(config.first,requests[config.first]),delay(5).then(()=>time(second,requests[second]))]);
    [prune,latest]=config.first==='prune'?pair:pair.reverse();
    elapsedCpu=process.cpuUsage(cpu);
    for(const undo of measured) undo();
    for(const stat of Object.values(sqlStats)) stat.ms=ms(stat.ms);""")
(lab / "service-arm.mjs").write_text(rewrite(arm,"      node: process.version,", "      node: process.version, settings, plans, sqliteVersion, sqlStats, elapsedCpu,"))
print(lab)
