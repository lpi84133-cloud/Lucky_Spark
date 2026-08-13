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

    // ------------------------------------------------------------------
    // Force every Android library subproject to compile against the same
    // compileSdk our app uses (36+). Some plugins ship pinned to 34/35
    // while their transitive deps (e.g. flutter_plugin_android_lifecycle)
    // demand 36 — Gradle's CheckAarMetadata then aborts the build.
    //
    // MUST be registered BEFORE the evaluationDependsOn(":app") block
    // below, otherwise the target projects are already evaluated and
    // Gradle refuses to attach the afterEvaluate callback.
    // See .cursor/rules/gray_part_pitfalls.md §2, §7.
    // ------------------------------------------------------------------
    afterEvaluate {
        extensions
            .findByType(com.android.build.gradle.LibraryExtension::class.java)
            ?.apply {
                if ((compileSdk ?: 0) < 36) {
                    compileSdk = 36
                }
            }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
