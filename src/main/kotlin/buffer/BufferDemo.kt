package org.example.buffer

class Buffer {
    private var item: Int = 0
    private var full: Boolean = false

    @Synchronized
    fun put(x: Int) {
        while (full) {
            (this as java.lang.Object).wait()
        }
        item = x
        full = true
        (this as java.lang.Object).notifyAll()
    }

    @Synchronized
    fun take(): Int {
        if (!full) {                       // БАГ: здесь должен быть while
            (this as java.lang.Object).wait()
        }
        if (!full) {                       // проверка, которая превращает баг в видимую ошибку
            throw IllegalStateException("take from empty buffer")
        }
        full = false
        (this as java.lang.Object).notifyAll()
        return item
    }
}

class Producer(private val buf: Buffer) : Thread() {
    override fun run() {
        buf.put(1)
        buf.put(2)
    }
}

class Consumer(private val buf: Buffer) : Thread() {
    override fun run() {
        buf.take()
    }
}

fun main(args: Array<String>) {
    val buf = Buffer()
    val c1 = Consumer(buf)
    val c2 = Consumer(buf)
    val p = Producer(buf)

    c1.start()
    c2.start()
    p.start()
    c1.join()
    c2.join()
    p.join()
}
