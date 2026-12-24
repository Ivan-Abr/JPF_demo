package org.example.deadlock

class Account(var balance: Int) {

    // Держим монитор своего счёта и, не отпуская его, берём монитор чужого
    @Synchronized
    fun transferTo(to: Account, amount: Int) {
        balance -= amount
        to.deposit(amount)
    }

    @Synchronized
    fun deposit(amount: Int) {
        balance += amount
    }
}

class Transfer(
    private val from: Account,
    private val to: Account,
    private val amount: Int
) : Thread() {
    override fun run() {
        from.transferTo(to, amount)
    }
}

fun main(args: Array<String>) {
    val a = Account(100)
    val b = Account(100)

    val t1 = Transfer(a, b, 10)   // блокирует a, затем b
    val t2 = Transfer(b, a, 20)   // блокирует b, затем a

    t1.start()
    t2.start()
    t1.join()
    t2.join()

    if (a.balance + b.balance != 200) {
        throw IllegalStateException("Money lost")
    }
}