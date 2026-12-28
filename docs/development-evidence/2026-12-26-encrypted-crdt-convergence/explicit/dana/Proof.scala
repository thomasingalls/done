import java.io.PrintWriter
import java.nio.file.{Files,Paths}
import scala.io.Source
import java.util.Base64

object Proof {
  // The verifier process gets just the verifying key. No calls to the prover
  // or access to the private witness are required for checking a proof.
  final class Backend(dir: String, role: String) {
    private val path = if (role == "author") "pk" else "vk"
    private val p = new ProcessBuilder(dir + "/letter",role,dir + "/" + path)
      .redirectError(ProcessBuilder.Redirect.INHERIT).start()
    private val in = new PrintWriter(p.getOutputStream,true)
    private val out = Source.fromInputStream(p.getInputStream).getLines()
    def ask(parts: String*): String = {
      require(parts.forall(_.matches("[a-zA-Z0-9+/=!?]+")))
      in.println(parts.mkString(" "))
      out.next()
    }
    def close(): Unit = { in.close(); require(p.waitFor() == 0) }
  }
  case class Opening(salt: String, letter: String)
  case class Public(commitment: String, proof: String)
  final class Author(dir: String) {
    private val engine = new Backend(dir,"author")
    def create(context: String, value: String): (Public,Opening) = {
      val Array(c,p,s) = engine.ask("issue",context,value).split(" ")
      (Public(c,p),Opening(s,value))
    }
    def close(): Unit = engine.close()
  }
  final class Verifier(dir: String) {
    private val engine = new Backend(dir,"reader")
    val fingerprint = Graph.hex(java.security.MessageDigest.getInstance("SHA-256")
      .digest(Files.readAllBytes(Paths.get(dir,"vk"))))
    // Per process cache of positive checks on immutable public inputs only.
    private val known = scala.collection.mutable.Set.empty[(String,Public)]
    def valid(context: String, a: Public): Boolean =
      known((context,a)) || (engine.ask("verify",context,a.commitment,a.proof) == "valid" &&
        known.add((context,a)))
    def matches(context: String, c: String, o: Opening): Boolean =
      engine.ask("open",context,c,o.salt,o.letter) == "valid"
    def close(): Unit = engine.close()
  }

  def main(args: Array[String]): Unit = {
    val author = new Author(args(0))
    val dana = new Verifier(args(0))
    try {
      val ctx = "01" * 32
      val pairs = ('a' to 'z').map(c => author.create(ctx,c.toString))
      val (fact,o) = pairs.head
      val (other,_) = author.create(ctx,o.letter)
      require(other.commitment != fact.commitment)
      pairs.foreach { case (f,value) =>
        require(dana.valid(ctx,f) && dana.matches(ctx,f.commitment,value))
      }
      require(!dana.valid("02" * 32,fact))
      require(!dana.valid(ctx,fact.copy(commitment=other.commitment)))
      require(!dana.matches(ctx,fact.commitment,o.copy(letter="b")))
      require(!dana.matches(ctx,other.commitment,o))
      val wrong = new Backend(args(0),"author")
      try require(wrong.ask("issue",ctx,"!") == "refused") finally wrong.close()
      println("letters=26 invalid-code=refused wrong-context/commitment/letter/opening=refused proof-bytes=" +
        Base64.getDecoder.decode(fact.proof).length)
    } finally { author.close(); dana.close() }
  }
}
