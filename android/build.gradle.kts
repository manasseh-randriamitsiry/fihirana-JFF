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

// Some Flutter plugins still pin an older compileSdk
// (android_intent_plus and package_info_plus declare 33, which AGP 9 rejects
// once their AndroidX dependencies require 34+). Compile every module against
// the same platform as the app so the AAR metadata check passes.
subprojects {
    val applyCompileSdk = {
        extensions.findByType(com.android.build.api.dsl.LibraryExtension::class.java)?.apply {
            compileSdk = 36
        }
        Unit
    }
    // :app may already be evaluated by the block above, so guard the hook.
    if (state.executed) applyCompileSdk() else afterEvaluate { applyCompileSdk() }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
