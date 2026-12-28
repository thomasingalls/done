import java.util.Base64
import javax.crypto.SecretKey
import javax.crypto.spec.SecretKeySpec

object Access {
  import Graph._
  import Packets._
  import Join._
  import Agreement._

  // Challenge and private delivery channel are provisioned independently
  // of the relay. The field key first travels in a completed package.
  case class Request(pin: Parent, challenge: String, channel: SecretKey) {
    def invite(k: SecretKey) = Invitation(pin,tag(channel),challenge,tag(k))
  }
  case class Package(capability: Wire, snapshot: Wire)
  private def check(request: Request, k: SecretKey, image: Replacement, grant: String,
                    votes: List[Signature], v: Proof.Verifier): Offer = {
    val o = Offer(request.invite(k),grant,image.rows,image.claim)
    require(quorum(request.pin,vote(o),votes),"no membership agreement")
    val state = o.checked(request.pin,v)
    state.display(image.openings,v)
    o
  }

  // This is the releasing old reader's gate. Agreement is about the
  // actual rows. Never consume a proposed set of openings from Bob.
  def release(request: Request, k: SecretKey, local: Replacement, proposed: Offer,
              votes: List[Signature], v: Proof.Verifier): Package = {
    val o = check(request,k,local,proposed.grant,votes,v)
    require(o.boundary == proposed.boundary)
    val rawKey = Base64.getEncoder.encodeToString(k.getEncoded)
    val data = List(o.invite.body,o.grant,rawKey) ::: votes.map(s => s.index + ":" + s.signed)
    Package(seal(request.channel,data.mkString("\n")),local.save(k))
  }

  def receive(request: Request, pkg: Package, v: Proof.Verifier): Open = {
    val body :: grant :: rawKey :: signed = open(request.channel,pkg.capability).split("\n",-1).toList
    val k = new SecretKeySpec(Base64.getDecoder.decode(rawKey),"AES")
    require(body == request.invite(k).body)
    val votes = signed.map { s =>
      val Array(i,sig) = s.split(":",2)
      Signature(i.toInt,sig)
    }
    val local = restore(k,pkg.snapshot)
    val o = check(request,k,local,grant,votes,v)
    new Open(request.pin,k,o.boundary,local.rows,local.openings,v)
  }

  final class Open private[Access](val pin: Parent, k: SecretKey, val boundary: String,
                                  rows: List[String], openings: Map[String,Proof.Opening],
                                  verifier: Proof.Verifier) {
    val state = pin.check(rows,verifier)
    val display = state.display(openings,verifier)
    def live(writerGrant: Option[String]): Live = {
      require(writerGrant.isDefined == (pin.field == "Q"))
      val facts = rows ::: writerGrant.toList
      val enabled = pin.check(facts,verifier,live=true)
      new Live(pin,k,boundary,facts,openings,enabled,verifier)
    }
  }

  // Only ready, visible puts in the positive path here. Original
  // signatures remain on the inner facts after re-encryption. Controls
  // and deletes have no opening. Replaying a known fact is idempotent.
  final class Live private[Access](pin: Parent, k: SecretKey, boundary: String,
                                  rows: List[String], openings: Map[String,Proof.Opening],
                                  val state: Facts.State, verifier: Proof.Verifier) {
    def display = state.display(openings,verifier)
    def outgoing(signed: String, value: Option[Proof.Opening]): Wire = {
      advance(signed,value)
      seal(k,List(boundary,signed,value.map(encode).getOrElse("")).mkString("\n"))
    }
    def accept(packet: Wire): Live = {
      val Array(id,row,o) = open(k,packet).split("\n",-1)
      require(id == boundary)
      advance(row,if (o.isEmpty) None else Some(decode(o)))
    }
    private def advance(row: String, value: Option[Proof.Opening]): Live = {
      val all = (rows :+ row).distinct
      val next = pin.check(all,verifier,live=true)
      val allowed = next.visible.map(_.event).toSet
      val retained = openings.filter(x => allowed(x._1))
      val result = value match {
        case Some(o) =>
          val one = Facts.review(List(row),pin.roster,verifier).events
          require(one.size == 1)
          val id = one.keys.head
          require(allowed(id))
          next.checkOpening(id,o,verifier)
          retained + (id -> o)
        case None =>
          require(!row.startsWith("typed1|") ||
            Facts.review(List(row),pin.roster,verifier).events.values.head.kind == "del")
          retained
      }
      next.display(result,verifier)
      new Live(pin,k,boundary,all,result,next,verifier)
    }
  }
}
