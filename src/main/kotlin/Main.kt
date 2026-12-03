package org.example

class Counter {
    var value: Int = 0

    // Неатомарное «прочитать-увеличить-записать»: здесь гонка данных
    fun increment() {
        value = value + 1
    }
}

class Worker(private val counter: Counter) : Thread() {
    override fun run() {
        counter.increment()
    }
}

fun main(args: Array<String>) {
    val counter = Counter()
    val t1 = Worker(counter)
    val t2 = Worker(counter)

    t1.start()
    t2.start()
    t1.join()
    t2.join()

    // Ожидаем 2, но при неудачном порядке потоков получится 1 (потерянное обновление)
    if (counter.value != 2) {
        throw IllegalStateException("Lost update: counter != 2")
    }
}
