import scala.util.Try
object Scenario {
  import Graph._
  import Packets._
  import Facts._
  import Proof._

  // Paired generation from the returning-author trace. Only this fixture
  // has author credentials, old epoch keys and reference history together.
  final class World(val t: Trace.Return, prover: Author) {
    val f = t.f
    val roster = f.roster
    val rights = t.rights.map(open(f.group,_))
    private def make(e: Edit, anchor: Option[Issued] = None) = {
      val a = anchor.map(_.header.creation)
      author(e.copy(target=a,preds=a.toList.map(_._2)),f.actors(e.author),prover)
    }
    val x = make(t.x)
    val y = make(t.y)
    val z = make(t.z,Some(x))
    val v = make(t.v,Some(y))
    val r = make(t.r)
    val d = make(t.d,Some(x))
    val owner = make(t.owner,Some(x))
    val q = make(t.r.copy(field="Q",order=1,letter="q"))
    val all = List(x,y,z,v,r,d,owner,q)
    val values = all.flatMap(a => a.opening.map(o => a.header.event -> o)).toMap
    def policy(kind: String, a: Issued): String =
      sign(f.actors("A1"),List("policy1","book",roster.slot("A1"),"P",kind,a.header.event).mkString("|"))
    val deny = policy("exclude",x)
    val hide = policy("withdraw",owner)
    val unknown = rights :+ y.statement
    val deleted = unknown ::: List(x.statement,d.statement)
    val excluded = unknown ::: List(x.statement,deny)
    val withdrawn = deleted ::: List(owner.statement,hide,deny,q.statement)
    val late = List(z,v,r)
    def inspect(rows: List[String], verifier: Verifier) = review(rows,roster,verifier)
    def select(state: State) = state.visible.map(h => h.event -> values(h.event)).toMap

    // Mirror the same new IDs as unit-valued operations into both unchanged
    // references. Never give these old test signatures or packets to Dana.
    def reference(rows: List[String], state: State): Unit = {
      val wire = rows.distinct.map { row =>
        if (row == deny) Loss.ruling(f,"exclude",x.header)
        else if (row == hide) Loss.ruling(f,"withdraw",owner.header)
        else if (rights.contains(row)) seal(f.group,row)
        else f.packet(all.find(_.statement == row).get.header)
      }
      val full = Trace.oracle(f,wire)
      val local = key()
      val (pin,image) = Basis.close(Compare.load(f,wire),local,None)
      val b = Basis.reopen(roster,local,pin,image)
      Compare.same(b.active,state.p)
      Compare.same(b.historical,state.history)
      Compare.same(b.other,state.q)
      require(full.raw.rows == state.p.rows && full.raw.status == state.p.status)
      require(full.history.status == state.history.status && full.verifiedHides == state.confirmed)
      require(full.p.isDefined == state.withdrawn.isEmpty && b.verifiedHides == state.confirmed)
      def letters(ids: List[Id]) = ids.map(i => all.find(a =>
        a.header.kind == "put" && a.header.creation == i).get.opening.get.letter).mkString
      require(state.visible.map(h => values(h.event).letter).mkString ==
        (if (full.p.isDefined) letters(full.raw.ids) else "") + letters(b.other.ids))
    }
  }

  def using(dir: String)(run: (World,Verifier) => Unit): Unit = {
    val author = new Author(dir)
    val reader = new Verifier(dir)
    try run(new World(Trace.restore(),author),reader)
    finally { author.close(); reader.close() }
  }
  def main(args: Array[String]): Unit = using(args(0)) { (w,verifier) =>
    import w._
    val worlds = List(deleted,excluded,unknown,withdrawn)
    val outcomes = worlds.map { rows =>
      val state = inspect(rows,verifier)
      reference(rows,state)
      val later = rows ::: late.map(_.statement)
      val next = inspect(later,verifier)
      reference(later,next)
      require(next.p.verdict(v.header) == "accepted" && next.p.verdict(r.header) == "accepted")
      require(next.visible.forall(_.event != x.header.event))
      val disclosed = select(next)
      val display = next.display(disclosed,verifier)
      require(display._1.isDefined == !rows.contains(hide))
      next.p.verdict(z.header)
    }
    require(outcomes == List("accepted","blocked","waiting","blocked"))
    val proof = x.statement.split("#")(1)
    val transplant = y.statement.takeWhile(_ != '#') + "#" + proof
    val forged = x.statement.replace(x.header.grant,y.header.grant.reverse)
    val resign = sign(f.actors("A2"),"typed1|" + x.header.copy(field="Q").body) + "#" + proof
    List(transplant,forged,resign,x.statement.takeWhile(_ != '#'),open(f.group,t.wx)).foreach { bad =>
      require(Try(inspect(rights :+ bad,verifier)).isFailure)
    }
    val current = inspect(deleted,verifier)
    require(Try(current.display(Map(y.header.event -> x.opening.get),verifier)).isFailure)
    println("scope and proof controls=6 differential cuts=8 z=" + outcomes.mkString("/"))
  }
}
