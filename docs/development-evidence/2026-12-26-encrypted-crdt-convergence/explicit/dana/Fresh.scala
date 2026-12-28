import java.util.Base64
import java.security.KeyFactory
import java.security.spec.X509EncodedKeySpec
import javax.crypto.spec.SecretKeySpec

// This entry point runs with a separately packaged class path.
object Fresh {
  import Graph._
  import Packets._
  import Join._

  def main(args: Array[String]): Unit = {
    for (name <- List("Trace","Loss","Basis","Scenario","Proof$Author","Packets$Fixture")) {
      require(scala.util.Try(Class.forName(name)).isFailure)
    }
    val lines = scala.io.Source.stdin.getLines()
    def read() = Base64.getDecoder.decode(lines.next())
    def packet() = read().toVector
    def packets() = List.fill(lines.next().toInt)(packet())
    def pub() = KeyFactory.getInstance("Ed25519").generatePublic(new X509EncodedKeySpec(read()))
    // The following fixed inputs model authenticated provisioning. No
    // sensitive value or fixture-derived expected verdict goes back out.
    val roster = Roster(pub(),List("A1","A2","B","C").map(a => a -> pub()).toMap)
    val vk = lines.next()
    val key = new SecretKeySpec(read(),"AES")
    val s = Start(roster,2,"Dana",fresh(),key,vk)
    val verifier = new Proof.Verifier(args(0))
    try {
      val reader = new Dana(s,verifier)
      println(s.challenge)
      System.out.flush()
      val p = Proposal(packets(),packet())
      val e = Evidence(packet(),packet())
      val disclosure = Disclosure(packets())
      val initial = reader.join(p,e,disclosure)
      val late = Return.Batch(packets(),packets())
      val updated = Return.Replica(s,initial.input,initial.openings,verifier).deliver(late)
      val result = updated.display
      // Only a harness assertion over shared state. Never sent to a relay.
      println(digest(updated.state.claim + "|" + result.toString))
    } finally verifier.close()
  }
}
