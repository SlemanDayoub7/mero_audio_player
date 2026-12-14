allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Keep the whole build on a single Android Gradle Plugin version. Some Flutter
// plugins (e.g. audio_service) pin their own AGP in a `buildscript` block, which
// makes Gradle download and run a second AGP just for that plugin. Forcing the
// root project's version avoids duplicated downloads and version skew.
val agpVersion = "8.9.1"

subprojects {
    buildscript {
        configurations.all {
            resolutionStrategy {
                eachDependency {
                    if (requested.group == "com.android.tools.build" && requested.name == "gradle") {
                        useVersion(agpVersion)
                    }
                }
            }
        }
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
