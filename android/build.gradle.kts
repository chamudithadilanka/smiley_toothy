allprojects {
    repositories {
        // Optional local copies of the release engines for slow connections.
        val engineCache = rootProject.file(".gradle/flutter-engine-maven")
        if (engineCache.isDirectory) {
            maven {
                url = engineCache.toURI()
                content {
                    includeModule("io.flutter", "armeabi_v7a_release")
                    includeModule("io.flutter", "arm64_v8a_release")
                    includeModule("io.flutter", "x86_64_release")
                }
            }
        }
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
