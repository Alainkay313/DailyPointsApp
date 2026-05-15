#!/data/data/com.termux/files/usr/bin/bash

mkdir -p .github/workflows
mkdir -p app/src/main/java/com/dailypoints/app
mkdir -p app/src/main/res/xml

cat > settings.gradle.kts <<'EOT'
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "DailyPointsApp"
include(":app")
EOT

cat > build.gradle.kts <<'EOT'
plugins {
    id("com.android.application") version "8.5.2" apply false
    id("org.jetbrains.kotlin.android") version "1.9.24" apply false
    id("org.jetbrains.kotlin.kapt") version "1.9.24" apply false
}
EOT

cat > gradle.properties <<'EOT'
org.gradle.jvmargs=-Xmx3072m -Dfile.encoding=UTF-8
android.useAndroidX=true
kotlin.code.style=official
android.nonTransitiveRClass=true
EOT

cat > .gitignore <<'EOT'
.gradle/
build/
app/build/
local.properties
*.apk
*.aab
.DS_Store
EOT

cat > README.md <<'EOT'
# DailyPointsApp

اپ اندروید فارسی برای ثبت فعالیت‌های روزانه فرزند، امتیازدهی مثبت و منفی، گزارش‌گیری، پاداش‌ها و خروجی CSV.

## Build APK

در GitHub روی تب Actions بروید و workflow به نام Build Debug APK را اجرا کنید.
بعد از پایان build، فایل APK از قسمت Artifacts قابل دانلود است.
EOT

cat > .github/workflows/build-apk.yml <<'EOT'
name: Build Debug APK

on:
  workflow_dispatch:
  push:
    branches:
      - main
      - master

jobs:
  build:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout project
        uses: actions/checkout@v4

      - name: Set up Java
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: 17

      - name: Set up Android SDK
        uses: android-actions/setup-android@v3

      - name: Install Android packages
        run: sdkmanager "platforms;android-35" "build-tools;35.0.0" "platform-tools"

      - name: Set up Gradle
        uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: 8.7

      - name: Build APK
        run: gradle assembleDebug

      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: DailyPoints-debug-apk
          path: app/build/outputs/apk/debug/app-debug.apk
EOT

cat > app/build.gradle.kts <<'EOT'
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.kapt")
}

android {
    namespace = "com.dailypoints.app"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.dailypoints.app"
        minSdk = 26
        targetSdk = 35
        versionCode = 1
        versionName = "1.0"
    }

    buildFeatures {
        compose = true
    }

    composeOptions {
        kotlinCompilerExtensionVersion = "1.5.14"
    }

    packaging {
        resources {
            excludes += "/META-INF/{AL2.0,LGPL2.1}"
        }
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.13.1")
    implementation("androidx.activity:activity-compose:1.9.1")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.8.4")
    implementation("androidx.lifecycle:lifecycle-viewmodel-compose:2.8.4")

    implementation(platform("androidx.compose:compose-bom:2024.06.00"))
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.ui:ui-text")
    implementation("androidx.compose.ui:ui-tooling-preview")
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.compose.material3:material3")
    debugImplementation("androidx.compose.ui:ui-tooling")

    implementation("androidx.room:room-runtime:2.6.1")
    implementation("androidx.room:room-ktx:2.6.1")
    kapt("androidx.room:room-compiler:2.6.1")
}
EOT

cat > app/src/main/AndroidManifest.xml <<'EOT'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-feature android:name="android.hardware.touchscreen" android:required="false" />

    <application
        android:theme="@style/AppTheme"
        android:label="امتیازهای روزانه"
        android:allowBackup="true"
        android:usesCleartextTraffic="false"
        android:supportsRtl="true">

        <provider
            android:name="androidx.core.content.FileProvider"
            android:authorities="com.dailypoints.app.fileprovider"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/file_paths" />
        </provider>

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:screenOrientation="portrait">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

    </application>
</manifest>
EOT

mkdir -p app/src/main/res/values
cat > app/src/main/res/values/styles.xml <<'EOT'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="AppTheme" parent="android:style/Theme.Material.Light.NoActionBar">
        <item name="android:fontFamily">sans</item>
        <item name="android:windowLightStatusBar">true</item>
        <item name="android:navigationBarColor">#FFFFFF</item>
    </style>
</resources>
EOT

cat > app/src/main/res/xml/file_paths.xml <<'EOT'
<?xml version="1.0" encoding="utf-8"?>
<paths xmlns:android="http://schemas.android.com/apk/res/android">
    <cache-path name="cache" path="." />
    <files-path name="files" path="." />
</paths>
EOT

cat > app/src/main/java/com/dailypoints/app/MainActivity.kt <<'EOT'
package com.dailypoints.app

import android.app.Application
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.FileProvider
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.room.*
import kotlinx.coroutines.flow.*
import kotlinx.coroutines.launch
import java.io.File
import java.time.LocalDate
import java.time.temporal.ChronoUnit

@Entity(tableName = "child_profile")
data class ChildProfile(
    @PrimaryKey val id: Int = 1,
    val name: String = "پسر من",
    val ageClass: String = ""
)

@Entity(tableName = "categories")
data class ActivityCategory(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val title: String,
    val defaultPoints: Int = 1
)

@Entity(tableName = "activities")
data class ActivityEntry(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val date: String,
    val categoryId: Long,
    val categoryTitle: String,
    val note: String,
    val points: Int
)

@Entity(tableName = "rewards")
data class Reward(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val title: String,
    val requiredPoints: Int
)

data class DashboardStats(
    val today: Int = 0,
    val week: Int = 0,
    val month: Int = 0,
    val all: Int = 0
)

data class ReportData(
    val total: Int = 0,
    val positiveCount: Int = 0,
    val negativeCount: Int = 0,
    val averagePerDay: Double = 0.0,
    val bestDay: String = "-",
    val worstDay: String = "-",
    val entries: List<ActivityEntry> = emptyList(),
    val byCategory: Map<String, Int> = emptyMap()
)

@Dao
interface AppDao {
    @Query("SELECT * FROM child_profile WHERE id = 1")
    fun profileFlow(): Flow<ChildProfile?>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun saveProfile(profile: ChildProfile)

    @Query("SELECT * FROM categories ORDER BY title")
    fun categoriesFlow(): Flow<List<ActivityCategory>>

    @Query("SELECT COUNT(*) FROM categories")
    suspend fun categoryCount(): Int

    @Insert
    suspend fun addCategory(category: ActivityCategory)

    @Delete
    suspend fun deleteCategory(category: ActivityCategory)

    @Query("UPDATE categories SET title = :title, defaultPoints = :points WHERE id = :id")
    suspend fun updateCategory(id: Long, title: String, points: Int)

    @Insert
    suspend fun addActivity(entry: ActivityEntry)

    @Delete
    suspend fun deleteActivity(entry: ActivityEntry)

    @Query("SELECT * FROM activities ORDER BY date DESC, id DESC")
    fun entriesFlow(): Flow<List<ActivityEntry>>

    @Query("SELECT * FROM activities WHERE date BETWEEN :start AND :end ORDER BY date DESC, id DESC")
    suspend fun entriesBetween(start: String, end: String): List<ActivityEntry>

    @Query("SELECT COALESCE(SUM(points),0) FROM activities WHERE date BETWEEN :start AND :end")
    suspend fun totalBetween(start: String, end: String): Int

    @Query("SELECT COALESCE(SUM(points),0) FROM activities")
    suspend fun totalAll(): Int

    @Query("SELECT * FROM rewards ORDER BY requiredPoints ASC")
    fun rewardsFlow(): Flow<List<Reward>>

    @Insert
    suspend fun addReward(reward: Reward)

    @Delete
    suspend fun deleteReward(reward: Reward)

    @Query("DELETE FROM activities")
    suspend fun clearActivities()

    @Query("DELETE FROM rewards")
    suspend fun clearRewards()
}

@Database(
    entities = [ChildProfile::class, ActivityCategory::class, ActivityEntry::class, Reward::class],
    version = 1,
    exportSchema = false
)
abstract class AppDatabase : RoomDatabase() {
    abstract fun dao(): AppDao

    companion object {
        @Volatile private var INSTANCE: AppDatabase? = null

        fun get(context: Context): AppDatabase {
            return INSTANCE ?: synchronized(this) {
                INSTANCE ?: Room.databaseBuilder(
                    context.applicationContext,
                    AppDatabase::class.java,
                    "daily_points.db"
                ).build().also { INSTANCE = it }
            }
        }
    }
}

class MainViewModel(app: Application) : AndroidViewModel(app) {
    private val dao = AppDatabase.get(app).dao()

    val profile = dao.profileFlow().stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), null)
    val categories = dao.categoriesFlow().stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())
    val entries = dao.entriesFlow().stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())
    val rewards = dao.rewardsFlow().stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())

    private val _stats = MutableStateFlow(DashboardStats())
    val stats: StateFlow<DashboardStats> = _stats

    private val _report = MutableStateFlow(ReportData())
    val report: StateFlow<ReportData> = _report

    init {
        viewModelScope.launch {
            if (dao.categoryCount() == 0) {
                listOf(
                    "تکالیف مدرسه" to 5,
                    "مسواک زدن" to 2,
                    "خواب به‌موقع" to 3,
                    "کمک در خانه" to 4,
                    "رفتار خوب" to 5,
                    "ورزش" to 3,
                    "مطالعه" to 4,
                    "استفاده زیاد از موبایل" to -3,
                    "بی‌احترامی" to -5,
                    "انجام ندادن وظایف" to -4
                ).forEach { dao.addCategory(ActivityCategory(title = it.first, defaultPoints = it.second)) }
            }
            dao.saveProfile(profile.value ?: ChildProfile())
            refreshStats()
        }
    }

    fun refreshStats() {
        viewModelScope.launch {
            val today = LocalDate.now()
            val weekStart = today.minusDays((today.dayOfWeek.value - 1).toLong())
            val monthStart = today.withDayOfMonth(1)

            _stats.value = DashboardStats(
                today = dao.totalBetween(today.toString(), today.toString()),
                week = dao.totalBetween(weekStart.toString(), today.toString()),
                month = dao.totalBetween(monthStart.toString(), today.toString()),
                all = dao.totalAll()
            )
        }
    }

    fun saveProfile(name: String, ageClass: String) {
        viewModelScope.launch {
            dao.saveProfile(ChildProfile(name = name.ifBlank { "پسر من" }, ageClass = ageClass))
        }
    }

    fun addActivity(date: String, category: ActivityCategory, note: String, points: Int) {
        viewModelScope.launch {
            dao.addActivity(
                ActivityEntry(
                    date = date,
                    categoryId = category.id,
                    categoryTitle = category.title,
                    note = note,
                    points = points
                )
            )
            refreshStats()
        }
    }

    fun deleteActivity(entry: ActivityEntry) {
        viewModelScope.launch {
            dao.deleteActivity(entry)
            refreshStats()
        }
    }

    fun addCategory(title: String, points: Int) {
        if (title.isBlank()) return
        viewModelScope.launch {
            dao.addCategory(ActivityCategory(title = title, defaultPoints = points))
        }
    }

    fun deleteCategory(category: ActivityCategory) {
        viewModelScope.launch { dao.deleteCategory(category) }
    }

    fun addReward(title: String, points: Int) {
        if (title.isBlank()) return
        viewModelScope.launch { dao.addReward(Reward(title = title, requiredPoints = points)) }
    }

    fun deleteReward(reward: Reward) {
        viewModelScope.launch { dao.deleteReward(reward) }
    }

    fun generateReport(start: String, end: String) {
        viewModelScope.launch {
            val list = dao.entriesBetween(start, end)
            val total = list.sumOf { it.points }
            val positive = list.count { it.points > 0 }
            val negative = list.count { it.points < 0 }
            val byDay = list.groupBy { it.date }.mapValues { it.value.sumOf { e -> e.points } }
            val byCategory = list.groupBy { it.categoryTitle }.mapValues { it.value.sumOf { e -> e.points } }
            val days = try {
                ChronoUnit.DAYS.between(LocalDate.parse(start), LocalDate.parse(end)).toInt() + 1
            } catch (_: Exception) {
                1
            }.coerceAtLeast(1)

            _report.value = ReportData(
                total = total,
                positiveCount = positive,
                negativeCount = negative,
                averagePerDay = total.toDouble() / days,
                bestDay = byDay.maxByOrNull { it.value }?.let { "${it.key} (${it.value})" } ?: "-",
                worstDay = byDay.minByOrNull { it.value }?.let { "${it.key} (${it.value})" } ?: "-",
                entries = list,
                byCategory = byCategory
            )
        }
    }

    fun exportCsv(context: Context, start: String, end: String) {
        viewModelScope.launch {
            val list = dao.entriesBetween(start, end)
            val csv = buildString {
                appendLine("date,category,note,points")
                list.forEach {
                    appendLine("${it.date},\"${it.categoryTitle}\",\"${it.note.replace("\"", "'")}\",${it.points}")
                }
            }
            val file = File(context.cacheDir, "daily_points_report_${start}_to_${end}.csv")
            file.writeText(csv, Charsets.UTF_8)

            val uri: Uri = FileProvider.getUriForFile(
                context,
                "com.dailypoints.app.fileprovider",
                file
            )

            val intent = Intent(Intent.ACTION_SEND).apply {
                type = "text/csv"
                putExtra(Intent.EXTRA_STREAM, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            context.startActivity(Intent.createChooser(intent, "اشتراک‌گذاری گزارش"))
        }
    }

    fun resetData() {
        viewModelScope.launch {
            dao.clearActivities()
            dao.clearRewards()
            refreshStats()
        }
    }
}

enum class Screen {
    Dashboard, Add, History, Reports, Rewards, Settings
}

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
                MaterialTheme(
                    colorScheme = lightColorScheme(
                        primary = Color(0xFF2563EB),
                        secondary = Color(0xFF059669),
                        background = Color(0xFFF8FAFC),
                        surface = Color.White
                    )
                ) {
                    DailyPointsApp()
                }
            }
        }
    }
}

@Composable
fun DailyPointsApp(vm: MainViewModel = viewModel()) {
    var screen by remember { mutableStateOf(Screen.Dashboard) }

    Scaffold(
        bottomBar = {
            NavigationBar {
                NavItem("خانه", screen == Screen.Dashboard) { screen = Screen.Dashboard }
                NavItem("ثبت", screen == Screen.Add) { screen = Screen.Add }
                NavItem("سوابق", screen == Screen.History) { screen = Screen.History }
                NavItem("گزارش", screen == Screen.Reports) { screen = Screen.Reports }
                NavItem("پاداش", screen == Screen.Rewards) { screen = Screen.Rewards }
            }
        }
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(Color(0xFFF8FAFC))
                .padding(padding)
                .padding(16.dp)
        ) {
            when (screen) {
                Screen.Dashboard -> DashboardScreen(vm) { screen = it }
                Screen.Add -> AddActivityScreen(vm)
                Screen.History -> HistoryScreen(vm)
                Screen.Reports -> ReportsScreen(vm)
                Screen.Rewards -> RewardsScreen(vm)
                Screen.Settings -> SettingsScreen(vm)
            }
        }
    }
}

@Composable
fun RowScope.NavItem(label: String, selected: Boolean, onClick: () -> Unit) {
    NavigationBarItem(
        selected = selected,
        onClick = onClick,
        icon = { Text(if (selected) "●" else "○") },
        label = { Text(label, fontSize = 11.sp) }
    )
}

@Composable
fun DashboardScreen(vm: MainViewModel, go: (Screen) -> Unit) {
    val profile by vm.profile.collectAsState()
    val stats by vm.stats.collectAsState()
    val rewards by vm.rewards.collectAsState()

    LaunchedEffect(Unit) { vm.refreshStats() }

    LazyColumn(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        item {
            Text("امتیازهای روزانه", fontSize = 26.sp, fontWeight = FontWeight.Bold)
            Text(profile?.name ?: "پسر من", color = Color.DarkGray)
        }

        item {
            CardBox {
                Text("خلاصه امتیازها", fontWeight = FontWeight.Bold, fontSize = 18.sp)
                Spacer(Modifier.height(10.dp))
                StatRow("امروز", stats.today)
                StatRow("این هفته", stats.week)
                StatRow("این ماه", stats.month)
                StatRow("کل امتیاز", stats.all)
            }
        }

        item {
            val nextReward = rewards.filter { it.requiredPoints > stats.all }.minByOrNull { it.requiredPoints }
            CardBox {
                Text("پاداش بعدی", fontWeight = FontWeight.Bold, fontSize = 18.sp)
                if (nextReward == null) {
                    Text("فعلاً پاداشی تعریف نشده یا همه پاداش‌ها رسیده‌اند.")
                } else {
                    Text("${nextReward.title} - ${nextReward.requiredPoints} امتیاز")
                    Text("مانده تا پاداش: ${nextReward.requiredPoints - stats.all} امتیاز")
                    LinearProgressIndicator(
                        progress = { (stats.all.toFloat() / nextReward.requiredPoints).coerceIn(0f, 1f) },
                        modifier = Modifier.fillMaxWidth().padding(top = 8.dp)
                    )
                }
            }
        }

        item {
            ButtonGrid(
                listOf(
                    "ثبت فعالیت جدید" to { go(Screen.Add) },
                    "گزارش‌گیری" to { go(Screen.Reports) },
                    "پاداش‌ها" to { go(Screen.Rewards) },
                    "تنظیمات" to { go(Screen.Settings) }
                )
            )
        }
    }
}

@Composable
fun StatRow(title: String, value: Int) {
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
        Text(title)
        Text(
            text = if (value >= 0) "+$value" else "$value",
            fontWeight = FontWeight.Bold,
            color = if (value >= 0) Color(0xFF047857) else Color(0xFFDC2626)
        )
    }
}

@Composable
fun AddActivityScreen(vm: MainViewModel) {
    val categories by vm.categories.collectAsState()
    var date by remember { mutableStateOf(LocalDate.now().toString()) }
    var expanded by remember { mutableStateOf(false) }
    var selected by remember(categories) { mutableStateOf(categories.firstOrNull()) }
    var note by remember { mutableStateOf("") }
    var points by remember(selected) { mutableStateOf((selected?.defaultPoints ?: 1).toString()) }
    var saved by remember { mutableStateOf(false) }

    LazyColumn(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        item { PageTitle("ثبت فعالیت جدید") }

        item {
            OutlinedTextField(
                value = date,
                onValueChange = { date = it },
                label = { Text("تاریخ، مثل 2026-05-15") },
                modifier = Modifier.fillMaxWidth()
            )
        }

        item {
            Box {
                OutlinedButton(onClick = { expanded = true }, modifier = Modifier.fillMaxWidth()) {
                    Text(selected?.title ?: "انتخاب دسته‌بندی")
                }
                DropdownMenu(expanded = expanded, onDismissRequest = { expanded = false }) {
                    categories.forEach { category ->
                        DropdownMenuItem(
                            text = { Text("${category.title} (${category.defaultPoints})") },
                            onClick = {
                                selected = category
                                points = category.defaultPoints.toString()
                                expanded = false
                            }
                        )
                    }
                }
            }
        }

        item {
            OutlinedTextField(
                value = note,
                onValueChange = { note = it },
                label = { Text("توضیح") },
                modifier = Modifier.fillMaxWidth(),
                minLines = 3
            )
        }

        item {
            OutlinedTextField(
                value = points,
                onValueChange = { points = it.filter { ch -> ch == '-' || ch.isDigit() } },
                label = { Text("امتیاز مثبت یا منفی") },
                modifier = Modifier.fillMaxWidth()
            )
        }

        item {
            Button(
                onClick = {
                    val cat = selected
                    if (cat != null) {
                        vm.addActivity(date, cat, note, points.toIntOrNull() ?: 0)
                        note = ""
                        saved = true
                    }
                },
                modifier = Modifier.fillMaxWidth().height(54.dp)
            ) {
                Text("ذخیره فعالیت")
            }
            if (saved) Text("ذخیره شد.", color = Color(0xFF047857), modifier = Modifier.padding(top = 8.dp))
        }
    }
}

@Composable
fun HistoryScreen(vm: MainViewModel) {
    val entries by vm.entries.collectAsState()

    LazyColumn(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        item { PageTitle("سوابق فعالیت‌ها") }

        if (entries.isEmpty()) {
            item { Text("هنوز فعالیتی ثبت نشده.") }
        } else {
            items(entries) { entry ->
                CardBox {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                        Text(entry.categoryTitle, fontWeight = FontWeight.Bold)
                        Text(
                            if (entry.points >= 0) "+${entry.points}" else "${entry.points}",
                            color = if (entry.points >= 0) Color(0xFF047857) else Color(0xFFDC2626),
                            fontWeight = FontWeight.Bold
                        )
                    }
                    Text(entry.date, fontSize = 12.sp, color = Color.Gray)
                    if (entry.note.isNotBlank()) Text(entry.note)
                    TextButton(onClick = { vm.deleteActivity(entry) }) {
                        Text("حذف")
                    }
                }
            }
        }
    }
}

@Composable
fun ReportsScreen(vm: MainViewModel) {
    val context = LocalContext.current
    val report by vm.report.collectAsState()
    var start by remember { mutableStateOf(LocalDate.now().withDayOfMonth(1).toString()) }
    var end by remember { mutableStateOf(LocalDate.now().toString()) }

    LazyColumn(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        item { PageTitle("گزارش‌گیری") }

        item {
            OutlinedTextField(
                value = start,
                onValueChange = { start = it },
                label = { Text("تاریخ شروع") },
                modifier = Modifier.fillMaxWidth()
            )
        }

        item {
            OutlinedTextField(
                value = end,
                onValueChange = { end = it },
                label = { Text("تاریخ پایان") },
                modifier = Modifier.fillMaxWidth()
            )
        }

        item {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Button(onClick = { vm.generateReport(start, end) }, modifier = Modifier.weight(1f)) {
                    Text("ساخت گزارش")
                }
                OutlinedButton(onClick = { vm.exportCsv(context, start, end) }, modifier = Modifier.weight(1f)) {
                    Text("خروجی CSV")
                }
            }
        }

        item {
            CardBox {
                Text("نتیجه گزارش", fontWeight = FontWeight.Bold, fontSize = 18.sp)
                StatRow("مجموع امتیاز", report.total)
                StatRow("فعالیت مثبت", report.positiveCount)
                StatRow("فعالیت منفی", report.negativeCount)
                Text("میانگین روزانه: ${"%.1f".format(report.averagePerDay)}")
                Text("بهترین روز: ${report.bestDay}")
                Text("بدترین روز: ${report.worstDay}")
            }
        }

        item {
            CardBox {
                Text("نمودار دسته‌بندی‌ها", fontWeight = FontWeight.Bold)
                Spacer(Modifier.height(8.dp))
                CategoryBars(report.byCategory)
            }
        }

        items(report.entries) { entry ->
            CardBox {
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    Text("${entry.date} - ${entry.categoryTitle}")
                    Text(if (entry.points >= 0) "+${entry.points}" else "${entry.points}")
                }
                if (entry.note.isNotBlank()) Text(entry.note)
            }
        }
    }
}

@Composable
fun CategoryBars(data: Map<String, Int>) {
    if (data.isEmpty()) {
        Text("برای این بازه داده‌ای وجود ندارد.")
        return
    }

    val max = data.values.maxOf { kotlin.math.abs(it) }.coerceAtLeast(1)

    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        data.forEach { (title, value) ->
            Text("$title: $value")
            Canvas(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(18.dp)
                    .background(Color(0xFFE5E7EB), RoundedCornerShape(8.dp))
            ) {
                val width = size.width * (kotlin.math.abs(value).toFloat() / max.toFloat())
                drawRect(
                    color = if (value >= 0) Color(0xFF10B981) else Color(0xFFEF4444),
                    size = Size(width, size.height)
                )
            }
        }
    }
}

@Composable
fun RewardsScreen(vm: MainViewModel) {
    val rewards by vm.rewards.collectAsState()
    val stats by vm.stats.collectAsState()
    var title by remember { mutableStateOf("") }
    var points by remember { mutableStateOf("") }

    LazyColumn(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        item { PageTitle("پاداش‌ها") }

        item {
            CardBox {
                OutlinedTextField(
                    value = title,
                    onValueChange = { title = it },
                    label = { Text("عنوان پاداش") },
                    modifier = Modifier.fillMaxWidth()
                )
                Spacer(Modifier.height(8.dp))
                OutlinedTextField(
                    value = points,
                    onValueChange = { points = it.filter { ch -> ch.isDigit() } },
                    label = { Text("امتیاز لازم") },
                    modifier = Modifier.fillMaxWidth()
                )
                Spacer(Modifier.height(8.dp))
                Button(
                    onClick = {
                        vm.addReward(title, points.toIntOrNull() ?: 0)
                        title = ""
                        points = ""
                    },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text("افزودن پاداش")
                }
            }
        }

        items(rewards) { reward ->
            CardBox {
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    Text(reward.title, fontWeight = FontWeight.Bold)
                    Text("${reward.requiredPoints} امتیاز")
                }
                val remaining = reward.requiredPoints - stats.all
                Text(if (remaining <= 0) "رسیده به پاداش" else "مانده: $remaining امتیاز")
                TextButton(onClick = { vm.deleteReward(reward) }) { Text("حذف") }
            }
        }
    }
}

@Composable
fun SettingsScreen(vm: MainViewModel) {
    val profile by vm.profile.collectAsState()
    val categories by vm.categories.collectAsState()
    var name by remember(profile) { mutableStateOf(profile?.name ?: "") }
    var ageClass by remember(profile) { mutableStateOf(profile?.ageClass ?: "") }
    var catTitle by remember { mutableStateOf("") }
    var catPoints by remember { mutableStateOf("1") }
    var confirmReset by remember { mutableStateOf(false) }

    LazyColumn(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        item { PageTitle("تنظیمات") }

        item {
            CardBox {
                Text("پروفایل فرزند", fontWeight = FontWeight.Bold)
                OutlinedTextField(value = name, onValueChange = { name = it }, label = { Text("نام") }, modifier = Modifier.fillMaxWidth())
                Spacer(Modifier.height(8.dp))
                OutlinedTextField(value = ageClass, onValueChange = { ageClass = it }, label = { Text("سن / کلاس") }, modifier = Modifier.fillMaxWidth())
                Spacer(Modifier.height(8.dp))
                Button(onClick = { vm.saveProfile(name, ageClass) }, modifier = Modifier.fillMaxWidth()) {
                    Text("ذخیره پروفایل")
                }
            }
        }

        item {
            CardBox {
                Text("افزودن دسته‌بندی", fontWeight = FontWeight.Bold)
                OutlinedTextField(value = catTitle, onValueChange = { catTitle = it }, label = { Text("نام دسته‌بندی") }, modifier = Modifier.fillMaxWidth())
                Spacer(Modifier.height(8.dp))
                OutlinedTextField(
                    value = catPoints,
                    onValueChange = { catPoints = it.filter { ch -> ch == '-' || ch.isDigit() } },
                    label = { Text("امتیاز پیش‌فرض") },
                    modifier = Modifier.fillMaxWidth()
                )
                Spacer(Modifier.height(8.dp))
                Button(
                    onClick = {
                        vm.addCategory(catTitle, catPoints.toIntOrNull() ?: 1)
                        catTitle = ""
                        catPoints = "1"
                    },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text("افزودن")
                }
            }
        }

        items(categories) { category ->
            CardBox {
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    Text(category.title)
                    Text("${category.defaultPoints}")
                }
                TextButton(onClick = { vm.deleteCategory(category) }) { Text("حذف") }
            }
        }

        item {
            CardBox {
                Text("ریست اطلاعات", fontWeight = FontWeight.Bold)
                Text("این گزینه فعالیت‌ها و پاداش‌ها را حذف می‌کند.")
                OutlinedButton(onClick = { confirmReset = true }, modifier = Modifier.fillMaxWidth()) {
                    Text("حذف اطلاعات")
                }
            }
        }
    }

    if (confirmReset) {
        AlertDialog(
            onDismissRequest = { confirmReset = false },
            confirmButton = {
                TextButton(onClick = {
                    vm.resetData()
                    confirmReset = false
                }) { Text("بله، حذف کن") }
            },
            dismissButton = {
                TextButton(onClick = { confirmReset = false }) { Text("لغو") }
            },
            title = { Text("حذف اطلاعات؟") },
            text = { Text("فعالیت‌ها و پاداش‌ها حذف می‌شوند. این کار قابل برگشت نیست.") }
        )
    }
}

@Composable
fun PageTitle(text: String) {
    Text(text, fontSize = 24.sp, fontWeight = FontWeight.Bold)
}

@Composable
fun CardBox(content: @Composable ColumnScope.() -> Unit) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(18.dp),
        colors = CardDefaults.cardColors(containerColor = Color.White),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Column(
            modifier = Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(6.dp),
            content = content
        )
    }
}

@Composable
fun ButtonGrid(items: List<Pair<String, () -> Unit>>) {
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        items.chunked(2).forEach { row ->
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                row.forEach { item ->
                    Button(
                        onClick = item.second,
                        modifier = Modifier.weight(1f).height(56.dp)
                    ) {
                        Text(item.first, textAlign = TextAlign.Center)
                    }
                }
                if (row.size == 1) Spacer(Modifier.weight(1f))
            }
        }
    }
}
EOT

echo "Project files created successfully."
