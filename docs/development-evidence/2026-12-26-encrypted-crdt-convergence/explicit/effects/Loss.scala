import javax.crypto.SecretKey
import scala.util.Try

object Loss {
  import Graph._
  import Packets._

  // A fixed-owner test policy. The document has two immutable root object IDs.
  // An owner can exclude an insertion in P or withdraw P itself. A withdrawal
  // with an unresolved historical context withholds P pending confirmation.
  def ruling(w: Fixture, kind: String, e: Edit, signer: String = "A1"): Wire = {
    val body = List("control1","book",w.roster.slot("A1"),"P",kind,e.event).mkString("|")
    seal(w.group,sign(w.actors(signer),body))
  }

  final class Projection(roster: Roster, k: SecretKey) {
    private val reader = new Reader(roster,k)
    private var exclusions = Set.empty[String]
    private var withdrawals = Set.empty[String]
    def receive(w: Wire): Boolean = Try {
      val msg = open(k,w)
      if (msg.startsWith("control1|")) {
        val Array("control1","book",owner,"P",action,event) =
          verify(roster.authors("A1"),msg).split("[|]",-1)
        require(owner == roster.slot("A1") && event.matches("[0-9a-f]{64}"))
        action match {
          case "exclude" => exclusions += event
          case "withdraw" => withdrawals += event
          case _ => throw new IllegalArgumentException("control")
        }
      } else require(reader.receive(w))
    }.isSuccess
    def accept(ws: List[Wire]): Unit = ws.foreach(w => require(receive(w)))
    def history = reader.view()
    def raw = reader.view("P",exclusions)
    def verifiedHides: Set[String] = {
      val original = history
      reader.retained.filter(e => e.field == "P" && e.author == "A1" &&
        withdrawals(e.event) && original.verdict(e) == "accepted").map(_.event).toSet
    }
    def p = if (withdrawals.nonEmpty) None else Some(raw.text)
    def q = reader.view("Q").text
  }

  def main(args: Array[String]): Unit = {
    for (field <- List("P","Q")) Offline.trial { dir =>
      val w = new Fixture(true)
      import w._
      val local = key()
      def reopen = new Offline.Branch(dir,local,group,roster,"C",actors("C"))
      val carol = reopen
      val x = read(Nil).insert(0,"x","A2",roster.slot("A2"),fresh(),"direct")
      val wx = packet(x)
      carol.observe(wx)
      val z = carol.typeAt(1,"z","direct")
      val r = carol.typeAt(0,"r","direct",field)
      val s = carol.typeAt(carol.preview("P").ids.indexOf(z.creation)+1,"s","direct")
      val List(wz,wr,ws) = reopen.outbox
      val ready = grants.values.toList
      val sink = new Projection(roster,group)
      sink.accept(ready ::: List(ws,wr))
      require(sink.raw.verdict(s) == "waiting" && sink.p.get + sink.q == "r")
      sink.accept(List(wz,wx))
      require(sink.p.contains(if (field == "P") "rxzs" else "xzs"))
      val before = sink.raw
      val exclude = ruling(w,"exclude",x)
      sink.accept(List(exclude))
      require(sink.p.get + sink.q == "r")
      require(sink.history.rows == before.rows)
      require(sink.raw.verdict(x) == "denied" && sink.raw.verdict(z) == "blocked" &&
        sink.raw.verdict(s) == "blocked")
      val cold = new Projection(roster,group)
      cold.accept(List(exclude,wx,wz,ws,wr) ::: ready.reverse)
      require(cold.raw == sink.raw && cold.q == sink.q)
      require(reopen.original == List(x,z,r,s))
      require(reopen.preview("P").text == before.text)
      println(s"r in $field early=r visible=${before.text} lost=${sink.p.get + sink.q} local=${reopen.preview("P").text}")

      // A1's text depends on z. A separate A1 control cites that exact
      // historical action. Keeping only the current projection exposes P.
      val ownerText = read(List(x,z)).insert(2,"o","A1",roster.slot("A1"),fresh(),"direct")
      val withdraw = ruling(w,"withdraw",ownerText)
      val wo = packet(ownerText)
      val unrelated = read(Nil).insert(0,"h","B",roster.slot("B"),fresh(),"direct")
      val wh = packet(unrelated)
      val edits = List(wx,wz,wr,ws,wo,wh)
      val forged = ruling(w,"withdraw",ownerText,"B")
      val expected = if (field == "P") "rh" else "h"
      val guard = new Projection(roster,group)
      guard.accept(ready ::: edits)
      require(!guard.receive(forged) && guard.p.isDefined)
      guard.accept(List(withdraw))
      require(guard.verifiedHides == Set(ownerText.event) && guard.p.isEmpty)
      guard.accept(List(exclude))
      require(guard.raw.verdict(ownerText) == "blocked" && guard.verifiedHides == Set(ownerText.event))
      require(guard.p.isEmpty && guard.raw.text == expected)
      val post = List(exclude,withdraw,wo,wh,wx,wz)
      var count = 0
      for (perm <- post.permutations) {
        val v = new Projection(roster,group)
        v.accept(ready ::: List(wr,ws))
        var seen = false
        perm.foreach { packet =>
          require(v.receive(packet))
          seen = seen || packet == withdraw
          if (seen) require(v.p.isEmpty)
          if (field == "Q") require(v.q == "r")
        }
        require(v.verifiedHides == Set(ownerText.event))
        require(v.raw.rows == guard.raw.rows && v.raw.status == guard.raw.status)
        require(v.raw.text == expected && v.p.isEmpty)
        count += 1
      }
      require(count == 720)
      println(s"withdraw P orders=$count r in $field raw=$expected guarded=hidden")
    }
  }
}
