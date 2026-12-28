object Continue {
  import Graph._
  import Packets._
  def main(args: Array[String]): Unit = {
    val w = new Fixture(true)
    import w._
    for (order <- List(BigInt(Long.MaxValue), BigInt(10).pow(19)-1, BigInt(10).pow(80)-1)) {
      val x = read(Nil).insert(0,"x","A2",roster.slot("A2"),fresh(),"direct").copy(order = order)
      val b = bob(List(grants("A2"),grants("C"),packet(x)))
      require(b.view().text == "x")
      val z = b.view().insert(1,"z","C",roster.slot("C"),fresh(),"direct")
      require(b.receive(packet(z)))
      val r = b.view().insert(0,"r","C",roster.slot("C"),fresh(),"direct")
      require(b.receive(packet(r)))
      require(b.view().text == "rxz")
      require(z.order == order+1 && r.order == order+2 && r.creation._1 > z.creation._1 && z.creation._1 > x.creation._1)
      println("order digits " + order.toString.length + ", two further edits " + b.view().text)
    }
  }
}
