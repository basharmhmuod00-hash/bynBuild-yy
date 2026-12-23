allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

subprojects {
    val fixNdk: () -> Unit = {
        val androidExt = extensions.findByName("android")
        if (androidExt != null) {
            try {
                val m = androidExt.javaClass.methods.firstOrNull {
                    it.name == "setNdkVersion" && it.parameterCount == 1
                }
                m?.invoke(androidExt, "27.2.12479018")
            } catch (_: Throwable) {
            }
        }
    }
    if (state.executed) {
        fixNdk()
    } else {
        afterEvaluate { fixNdk() }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
