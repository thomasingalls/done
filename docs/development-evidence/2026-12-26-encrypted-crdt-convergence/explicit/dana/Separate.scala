import java.io.PrintWriter
import java.nio.file.{Files,Paths,Path}
import java.util.Base64
import java.util.jar.{JarFile,JarOutputStream,JarEntry}
import scala.collection.JavaConverters._
import scala.util.Try

object Separate {
  import Graph._
  import Packets._
  import Join._

  def location(c: Class[_]) = Paths.get(c.getProtectionDomain.getCodeSource.getLocation.toURI)
  // Carry only the reader adapters and the sequence interpreter. The old
  // implementations and the fixture itself are absent from this jar.
  def restricted(dir: Path): Path = {
    val jar = dir.resolve("reader.jar")
    val output = new JarOutputStream(Files.newOutputStream(jar))
    try {
      val permit = Set("Graph","Packets","BFT_RGA","Join","Facts","Proof","Fresh","Return")
      for (file <- List(location(Graph.getClass),location(Fresh.getClass)).distinct) {
        val in = new JarFile(file.toFile)
        try {
          for (item <- in.entries.asScala if item.getName.endsWith(".class")) {
            val name = item.getName.stripSuffix(".class")
            if (permit(name.takeWhile(_ != '$')) &&
              !List("Proof$Author","Packets$Fixture","Return$Reconnect").exists(name.startsWith)) {
              output.putNextEntry(new JarEntry(item.getName))
              val data = in.getInputStream(item)
              try data.transferTo(output) finally data.close()
              output.closeEntry()
            }
          }
        } finally in.close()
      }
    } finally output.close()
    jar
  }
  def main(args: Array[String]): Unit = Scenario.using(args(0)) { (w,verifier) =>
    import w._
    Offline.trial { dir =>
      val jar = restricted(dir)
      List("vk","letter").foreach(n => Files.copy(Paths.get(args(0),n),dir.resolve(n)))
      require(dir.resolve("letter").toFile.setExecutable(true,true))
      val cp = jar.toString + java.io.File.pathSeparator + location(scala.Option.getClass)
      for ((label,rows) <- List("deleted"->deleted,"excluded"->excluded,
          "unknown"->unknown,"withdrawn"->withdrawn)) {
        val old = oldPackets(w,rows)
        val local = key()
        val image = replace(roster,f.group,old,verifier).save(local)
        val observer = replace(roster,f.group,old.reverse,verifier)
        val epoch = key()
        val child = new ProcessBuilder("java","-Xmx256m","-cp",cp,"Fresh",dir.toString)
          .directory(dir.toFile).redirectError(ProcessBuilder.Redirect.INHERIT).start()
        val pipe = new PrintWriter(child.getOutputStream,true)
        def send(b: Array[Byte]): Unit = pipe.println(Base64.getEncoder.encodeToString(b))
        def emit(p: Wire): Unit = send(p.toArray)
        def group(ps: List[Wire]): Unit = { pipe.println(ps.size); ps.foreach(emit) }
        val response = scala.io.Source.fromInputStream(child.getInputStream).getLines()
        try {
          send(roster.root.getEncoded)
          List("A1","A2","B","C").foreach(a => send(roster.authors(a).getEncoded))
          pipe.println(verifier.fingerprint)
          send(epoch.getEncoded)
          val nonce = response.next()
          require(nonce.matches("[0-9a-f]{32}"))
          val s = Start(roster,2,"Dana",nonce,epoch,verifier.fingerprint)
          val p = restore(local,image).propose(epoch)
          val e = evidence(s,observer.rows,f.owner,f.actors("A1"))
          val disclosure = disclose(s,observer,p,e,verifier)
          val granted = new Dana(s,verifier).join(p,e,disclosure)
          group(p.facts.reverse)
          emit(p.claim)
          emit(e.grant)
          emit(e.observed)
          group(disclosure.values)
          Offline.trial { journal =>
            val device = key()
            List(x,z,r,y,v).zipWithIndex.foreach { case (i,n) => Return.retain(journal,device,n,i) }
            val lateBatch = new Return.Reconnect(journal,device,s,verifier).drain(granted)
            group(lateBatch.facts)
            group(lateBatch.values)
            // A past read-only participant keeps the old epoch key.
            val oldReader = f.group
            require(old.exists(o => open(oldReader,o).contains(x.opening.get.salt)) == rows.contains(x.statement))
            val now = p.facts ::: List(p.claim,e.grant,e.observed) :::
              disclosure.values ::: lateBatch.facts ::: lateBatch.values
            require(now.forall(w => Try(open(oldReader,w)).isFailure))
          }
          pipe.close()
          val allRows = rows ::: late.map(_.statement)
          val expected = inspect(allRows,verifier)
          reference(allRows,expected)
          val result = expected.display(select(expected),verifier)
          require(response.next() == digest(expected.claim + "|" + result.toString))
          require(child.waitFor() == 0)
          println(label + " cold reader=agrees old epoch cannot read new delivery")
        } finally {
          pipe.close()
          if (child.isAlive) child.destroyForcibly().waitFor()
        }
      }
    }
  }
}
