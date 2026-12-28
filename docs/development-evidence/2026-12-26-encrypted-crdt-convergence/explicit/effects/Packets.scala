import java.nio.charset.StandardCharsets.UTF_8
import java.security.{KeyPair, KeyPairGenerator, PublicKey, SecureRandom, Signature}
import java.util.Base64
import javax.crypto.{Cipher, SecretKey}
import javax.crypto.spec.{GCMParameterSpec, SecretKeySpec}
import scala.util.Try

// Generated closed roster. The authority supplies one immutable certificate
// per slot in this trial. It has no role in sequencing or publishing edits.
object Packets {
  import Graph._
  type Wire = Vector[Byte]
  private val rng = new SecureRandom
  private def random(n: Int) = { val a = new Array[Byte](n); rng.nextBytes(a); a }
  def fresh() = hex(random(16))
  def key() = new SecretKeySpec(random(32),"AES")
  def pair() = KeyPairGenerator.getInstance("Ed25519").generateKeyPair()
  private def b64(b: Array[Byte]) = Base64.getEncoder.encodeToString(b)
  def sign(by: KeyPair, body: String): String = {
    val s = Signature.getInstance("Ed25519")
    s.initSign(by.getPrivate)
    s.update(bytes(body))
    body + "~" + b64(s.sign())
  }
  def verify(pub: PublicKey, signed: String): String = {
    val Array(body,proof) = signed.split("~",-1)
    val v = Signature.getInstance("Ed25519")
    v.initVerify(pub)
    v.update(bytes(body))
    require(v.verify(Base64.getDecoder.decode(proof)))
    body
  }
  def seal(k: SecretKey, signed: String): Wire = {
    val iv = random(12)
    val cipher = Cipher.getInstance("AES/GCM/NoPadding")
    cipher.init(Cipher.ENCRYPT_MODE,k,new GCMParameterSpec(128,iv))
    (iv ++ cipher.doFinal(bytes(signed))).toVector
  }
  def open(k: SecretKey, w: Wire): String = {
    val cipher = Cipher.getInstance("AES/GCM/NoPadding")
    cipher.init(Cipher.DECRYPT_MODE,k,new GCMParameterSpec(128,w.take(12).toArray))
    new String(cipher.doFinal(w.drop(12).toArray),UTF_8)
  }
  private def decode(s: String): Edit = {
    val Array("effects1",doc,f,a,g,n,op,clock,c,t,ps,claim,index) = s.split("[|]",-1)
    val target = if (t.isEmpty) None else {
      val Array(i,h) = t.split(":",-1)
      Some((i,h))
    }
    val e = Edit(doc,f,a,g,n,op,BigInt(clock),c,target,if (ps.isEmpty) Nil else ps.split(",").toList,
      claim,index.toInt)
    require(e.body == s)
    e
  }
  case class Cert(actor: String, slot: String, fields: String) {
    def body = List("rights1","book",actor,slot,fields).mkString("|")
  }
  case class Roster(root: PublicKey, authors: Map[String,PublicKey]) {
    def slot(a: String) = digest("slot1|book|" + b64(root.getEncoded) + "|" + a + "|" + b64(authors(a).getEncoded))
    def edit(s: String): Edit = {
      val a = s.split("[|]",5)(3)
      val e = decode(verify(authors(a),s))
      require(e.doc == "book" && Set("P","Q")(e.field) && e.author == a && e.grant == slot(a))
      e
    }
    def cert(s: String): Cert = {
      val Array("rights1","book",a,g,fields) = verify(root,s).split("[|]",-1)
      require(g == slot(a) && Set("P","Q","PQ")(fields))
      Cert(a,g,fields)
    }
  }

  // Authenticated inputs only. Missing grant and proved out-of-scope
  // are intentionally different. Re-evaluate on every finite delivery.
  final class Reader(roster: Roster, k: SecretKey) {
    private var known = List.empty[Edit]
    private var rights = Map.empty[String,Cert]
    def receive(w: Wire): Boolean = Try {
      val signed = open(k,w)
      if (signed.startsWith("rights1|")) {
        val c = roster.cert(signed)
        require(rights.get(c.slot).forall(_ == c))
        rights += c.slot -> c
      } else {
        val e = roster.edit(signed)
        if (!known.contains(e)) known = known :+ e
      }
    }.isSuccess
    def retained = known
    def view(field: String = "P", excluded: Set[String] = Set.empty): View = read(known,field,e => rights.get(e.grant) match {
      case Some(_) if e.kind == "put" && excluded(e.event) => "denied"
      case None => "unproved"
      case Some(c) if c.fields.contains(e.field) => "eligible"
      case _ => "denied"
    })
  }
  final class Fixture(allowX: Boolean) {
    val owner = pair()
    val actors = List("A1","A2","B","C").map(a => a -> pair()).toMap
    val roster = Roster(owner.getPublic,actors.map { case (a,k) => a -> k.getPublic })
    val group = key()
    val grants = actors.keys.map { a =>
      val c = Cert(a,roster.slot(a),if (a == "A2" && !allowX) "Q" else "PQ")
      a -> seal(group,sign(owner,c.body))
    }.toMap
    def packet(e: Edit) = seal(group,sign(actors(e.author),e.body))
    def bob(packets: List[Wire]): Reader = {
      val r = new Reader(roster,group)
      packets.foreach(w => require(r.receive(w)))
      r
    }
  }
}
