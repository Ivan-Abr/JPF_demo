plugins {
    kotlin("jvm") version "2.3.10"
}

group = "org.example"
version = "1.0-SNAPSHOT"

repositories {
    mavenCentral()
}

dependencies {
    testImplementation(kotlin("test"))
}

kotlin {
    jvmToolchain(11)
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11)
        freeCompilerArgs.addAll(
            "-Xno-param-assertions",
            "-Xno-call-assertions",
            "-Xno-receiver-assertions",
            "-Xstring-concat=inline",
            "-Xlambdas=class",
            "-Xsam-conversions=class"
        )
    }
}

tasks.test {
    useJUnitPlatform()
}

tasks.register<Exec>("jpf") {
    group = "verification"
    dependsOn("classes")
    environment("SKIP_BUILD", "1")
    commandLine("bash", "jpf.sh", "race.jpf")
}
