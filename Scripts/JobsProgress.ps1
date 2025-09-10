$totalJobs = 5
$completedJobs = 0

# Function to simulate job work
function Start-JobSimulation {
    param ($jobNumber)

    # Simulate work with a delay
    Start-Sleep -Seconds (Get-Random -Minimum 5 -Maximum 15)
    return $jobNumber
}

# Start jobs and monitor progress
$jobs = @()
for ($i = 1; $i -le $totalJobs; $i++) {
    $jobs += [PSCustomObject]@{ 
        JobNumber = $i
        Job = Start-Job { param ($jobNumber) Start-JobSimulation -jobNumber $jobNumber } -ArgumentList $i
    }
}

# Monitor job completion and update progress
foreach ($job in $jobs) {
    $job.Job | Wait-Job
    $completedJobs++
    $percentComplete = ($completedJobs / $totalJobs) * 100
    Write-Progress -Activity "Running jobs" -Status "Job $($job.JobNumber) completed" -PercentComplete $percentComplete
}

# Clean up jobs
$jobs.Job | ForEach-Object { $_ | Remove-Job }
