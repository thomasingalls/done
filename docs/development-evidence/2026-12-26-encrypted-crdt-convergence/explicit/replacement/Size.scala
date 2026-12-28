object Size {
  import Graph._
  import Packets._
  import Basis._
  def main(args: Array[String]): Unit = {
    val f = new Fixture(true)
    import f._
    val local = key()
    val rights = grants.values.toList
    val root = read(Nil).insert(0,"p","A2",roster.slot("A2"),fresh(),"direct")
    val v = read(List(root))
    val one = v.insert(1,"a","C",roster.slot("C"),fresh(),"direct")
    val base = List(packet(root),packet(one))
    println("shape,n,edits,full_wire_bytes,table_bytes,image_bytes,image_plus_pin,kept_letters")
    for (shape <- List("distinct","repeat"); n <- List(1,8,32,128,512)) {
      val leaves = if (shape == "repeat") List(one) else
        one :: List.fill(n-1)(v.insert(1,"a","C",roster.slot("C"),fresh(),"direct"))
      val creations = base ::: leaves.tail.map(packet)
      val erasures = List.tabulate(n)(i => packet(Trace.erase(f,leaves(i % leaves.size))))
      val packets = rights ::: creations ::: erasures
      val initial = Compare.load(f,packets)
      val (pin,wire) = close(initial,local,None)
      val s = reopen(roster,local,pin,wire)
      val kept = s.facts.values.map(_.letter.length).sum
      require(s.p.contains("p") && kept == 1 && s.facts.size == packets.length - rights.length)
      // No deep full-graph replay needed to count stored bytes.
      if (n <= 8) Compare.check(f,packets,s)
      val late = Edit("book","P","A2",roster.slot("A2"),fresh(),"put",3,"b",
        Some(one.creation),List(one.address),"direct",-1)
      val wb = packet(late)
      val after = s.receive(roster,group,wb)
      require(after.p.contains("pb"))
      if (n <= 8) Compare.check(f,packets :+ wb,after)
      val pinBytes = 32 + 8 + 32 // fixed-width binary scope, generation, digest
      println(List(shape,n,s.facts.size,packets.map(_.size).sum,bytes(s.encode).length,
        wire.size,wire.size + pinBytes,kept).mkString(","))
    }
  }
}
