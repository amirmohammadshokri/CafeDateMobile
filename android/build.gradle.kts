allprojects {
    repositories {
        // اختیاری: استفاده از فایل‌های Flutter موجود در حافظهٔ ساخت، بدون دریافت مجدد.
        val localFlutter = System.getenv("CAFE_DATE_FLUTTER_MAVEN")
        if (!localFlutter.isNullOrBlank()) {
            exclusiveContent {
                forRepository { maven { url = uri(localFlutter) } }
                filter { includeGroup("io.flutter") }
            }
        }

        val mirror = System.getenv("CAFE_DATE_MAVEN_MIRROR")
        if (!mirror.isNullOrBlank()) {
            maven("$mirror/google")
            maven("$mirror/central")
            maven("$mirror/gradle-plugin")
        }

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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
