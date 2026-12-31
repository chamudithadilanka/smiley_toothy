import java.util.Base64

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

// Flutter's ads plugin chooses its Android SDK from dart-defines at
// configuration time. Opt in for debug runs only, keeping app defines intact.
val requestedTasks = gradle.startParameter.taskNames
if (requestedTasks.any { it.endsWith("Debug", ignoreCase = true) } &&
    requestedTasks.none { it.contains("Release", true) || it.contains("Profile", true) }) {
    project(":google_mobile_ads") {
        val defines = providers.gradleProperty("dart-defines").orNull.orEmpty()
        val nextGen = Base64.getEncoder().encodeToString("USE_NEXT_GEN_SDK=true".toByteArray())
        extra["dart-defines"] = listOf(defines, nextGen).filter { it.isNotEmpty() }.joinToString(",")
    }
}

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
