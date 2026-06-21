$csv = Import-Csv 'c:\Users\gsvkv\project\student_performance_updated_1000.csv'
$records = @()
$counter = 1

# Track every ID already written to the output to prevent any duplicates
$usedIds = @{}

foreach ($row in $csv) {
    $name = $row.Name
    $gender = $row.Gender
    $attendance = $row.AttendanceRate
    $studyHours = $row.StudyHoursPerWeek
    $prevGrade = $row.PreviousGrade
    $ec = $row.ExtracurricularActivities
    $ps = $row.ParentalSupport
    $fg = $row.FinalGrade
    $oc = $row.'Online Classes Taken'
    $sh = $row.'Study Hours'
    $attPct = $row.'Attendance (%)'

    if ([string]::IsNullOrWhiteSpace($name) -or [string]::IsNullOrWhiteSpace($gender) -or
        [string]::IsNullOrWhiteSpace($attendance) -or [string]::IsNullOrWhiteSpace($studyHours) -or
        [string]::IsNullOrWhiteSpace($prevGrade) -or [string]::IsNullOrWhiteSpace($ec) -or
        [string]::IsNullOrWhiteSpace($ps) -or [string]::IsNullOrWhiteSpace($fg) -or
        [string]::IsNullOrWhiteSpace($oc) -or [string]::IsNullOrWhiteSpace($sh) -or
        [string]::IsNullOrWhiteSpace($attPct)) {
        continue
    }

    $studyHoursVal = [double]$studyHours
    $attendanceVal = [double]$attendance
    $prevGradeVal  = [double]$prevGrade
    $fgVal         = [double]$fg
    $ecVal         = [int][double]$ec
    $shVal         = [double]$sh
    $attPctVal     = [double]$attPct

    # Skip outliers: screen time [0,5], sleep proxy [20,120], grade [0,100], attendance [0,100]
    if ($studyHoursVal -lt 0 -or $attendanceVal -gt 100 -or $fgVal -lt 0 -or $fgVal -gt 100 -or
        $shVal -lt 0 -or $shVal -gt 5 -or $attPctVal -lt 20 -or $attPctVal -gt 120) { continue }

    # Determine base ID
    $rawSid = $row.StudentID
    if ([string]::IsNullOrWhiteSpace($rawSid)) {
        $baseKey = 'GEN' + $counter
    } else {
        $baseKey = [string]([int][double]$rawSid)
    }

    # Ensure uniqueness: if already used, append -2, -3, etc.
    $idKey = $baseKey
    if ($usedIds.ContainsKey($idKey)) {
        $suffix = 2
        while ($usedIds.ContainsKey($baseKey + '-' + $suffix)) { $suffix++ }
        $idKey = $baseKey + '-' + $suffix
    }
    $usedIds[$idKey] = $true

    $ocBool    = if ($oc -eq 'True') { 'true' } else { 'false' }
    $cleanName = $name -replace '"', '\"' -replace "'", "\'"

    # SleepHours encoded in 'Attendance (%)' column (divide by 10 to get hours)
    # ScreenTime encoded in 'Study Hours' extra column
    $sleepHours = [math]::Round($attPctVal / 10.0, 1)
    $screenTime = [math]::Round($shVal, 1)

    $record = '  {"StudentID": "STU' + $idKey + '", "Name": "' + $cleanName + '", "Gender": "' + $gender + '", "AttendanceRate": ' + $attendanceVal + ', "StudyHoursPerWeek": ' + $studyHoursVal + ', "PreviousGrade": ' + $prevGradeVal + ', "ExtracurricularActivities": ' + $ecVal + ', "ParentalSupport": "' + $ps + '", "FinalGrade": ' + $fgVal + ', "OnlineClassesTaken": ' + $ocBool + ', "SleepHours": ' + $sleepHours + ', "ScreenTime": ' + $screenTime + '}'
    $records += $record
    $counter++
}

$output  = "// Student Performance Dataset - Parsed from student_performance_updated_1000.csv`n"
$output += "// Clean records: no missing values, no outliers, all StudentIDs unique`n"
$output += "window.studentDataset = [`n"
$output += ($records -join ",`n")
$output += "`n];`n"

[System.IO.File]::WriteAllText('c:\Users\gsvkv\project\dataset.js', $output, [System.Text.Encoding]::UTF8)

Write-Host "Generated dataset.js with $($records.Count) clean records"
