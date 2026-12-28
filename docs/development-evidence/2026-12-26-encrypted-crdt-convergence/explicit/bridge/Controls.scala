// Compile against both unmodified upstream Scala exports. This driver supplies
// hashes, graph ancestry, time generation and independent user observations.
object Controls {
  import BFT_RGA.{Abs_fset, seta, fset, Insert, Delete, operation}
  type Node = (fset[String],operation[String,String,BigInt])
  type Id = (String,String)
  def finite[A](xs: List[A]): fset[A] = Abs_fset(seta(xs))
  def contents[A](s:fset[A]) = fset(s).asInstanceOf[seta[A]].a
  def hash(n:Node):String = {
    val bytes = n.toString.getBytes("UTF-8") // single predecessor fixtures
    java.security.MessageDigest.getInstance("SHA-256").digest(bytes).map(b=>f"${b&255}%02x").mkString
  }
  def ancestor(g:fset[Node])(a:Node)(b:Node):Boolean =
    contents(b._1).exists(h => h==hash(a) || contents(g).exists(x=>hash(x)==h && ancestor(g)(a)(x)))
  def stamp(n:Int) = f"$n%04d"
  def ins(c:Char,time:Int,after:Option[Id],seen:List[Node]):Node =
    (finite(seen.map(hash)), Insert(BigInt(c.toInt),stamp(time),after))
  def id(n:Node):Id = (BFT_RGA.ref_id(n._2).get,hash(n))
  def admit(ns:List[Node]):List[Node] = {
    val run = BFT_RGA.rga_check_and_apply(ancestor _,hash _)
    ns.foldLeft((List.empty[Node],finite(List.empty[Node])))((s,n)=>run(s)(n))._1
  }
  def text(ns:List[Node]):String = {
    require(admit(ns)==ns)
    val rows = ns.foldLeft(List.empty[(Id,(BigInt,Boolean))])((s,n) =>
      BFT_RGA.interpret_op_integer(hash _)(n)(s).get)
    rows.collect { case (_, (v,false))=>v.toInt.toChar }.mkString
  }
  def move(time:Int,who:Int,parent:Int,child:Int=9) =
    generated.Move((BigInt(time),BigInt(who)),BigInt(parent),"",BigInt(child))
  def parents(ms:List[generated.operation[(BigInt,BigInt),BigInt,String]],child:Int) =
    generated.hm_lookup(BigInt(child),generated.integer_apply_ops(ms)._2).map(_._2.toInt)
  def main(args:Array[String]):Unit = {
    var count=0
    for(run<-0 until 32) {
      val start=run*10
      val abc="abc".zipWithIndex.foldLeft(List.empty[Node]) {
        case (ns,(c,i)) => ns :+ ins(c,start+i,ns.lastOption.map(id),ns.takeRight(1))
      }
      for(pos<-0 to 3) {
        val x=ins('X',start+3,abc.take(pos).lastOption.map(id),abc.takeRight(1))
        require(text(abc :+ x)=="abc".patch(pos,"X",0))
        count+=1
      }
      val m=List(move(start,1,1),move(start+1,1,2))
      require(parents(m,9)==Some(2) && parents(m.reverse,9)==Some(2))
    }
    val p=ins('p',1,None,Nil)
    for((c,d)<-List(('X','Y'),('Y','X'))) {
      val x=ins(c,2,Some(id(p)),List(p))
      val y=ins(d,3,Some(id(p)),List(x))
      require(text(List(p,x,y))==s"p$d$c")
      val stale=ins(d,0,Some(id(p)),List(x))
      require(text(List(p,x,stale))==s"p$c$d") // valid, wrong honest cursor
      val m=List(move(2,c,c),move(3,d,d))
      require(parents(m,9)==Some(d.toInt) && parents(m.reverse,9)==Some(d.toInt))
    }
    val fork=ins('q',1,None,Nil)
    val base=List(p,fork)
    val erase:Node=(finite(List(hash(p))),Delete(id(p)))
    val bad:Node=(erase._1,Delete(id(fork)))
    require(text(base :+ erase)=="q" && admit(base :+ bad)==base)
    val cycle=List(move(1,1,1,2),move(1,2,2,1))
    for(ms<-List(cycle,cycle.reverse)) {
      require(parents(ms,2)==Some(1) && parents(ms,1).isEmpty)
    }
    val duplicateTime=List(move(1,1,1),move(1,1,2))
    require(parents(duplicateTime,9)!=parents(duplicateTime.reverse,9))
    println(s"$count cursor positions, 32 moves both deliveries, XY/YX, low stamps, ancestor delete, cycle and equal-time controls OK")
  }
}
