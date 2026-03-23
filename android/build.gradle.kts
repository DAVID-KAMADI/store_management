// Top-level Gradle configuration

buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // Needed for Firebase / Google services plugin

    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Keep your existing build output redirection setup
val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
