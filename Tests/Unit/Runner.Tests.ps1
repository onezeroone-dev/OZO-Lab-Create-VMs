# Tests of the unit-test runner's own exit code, Tests\Invoke-UnitTests.ps1, run as a -File child on a copy that has its own small Unit folder (1.0.3)
BeforeAll {
    $script:RunnerPath = (Resolve-Path -LiteralPath (Join-Path -Path $PSScriptRoot -ChildPath "..\Invoke-UnitTests.ps1")).ProviderPath
    # The child is the edition and bitness these tests run in, so it finds the same Pester
    $script:Exe = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName

    # Copy the runner beside a Unit folder that holds only the given test file, run it as a -File child and return its output and exit code
    Function Invoke-RunnerCopy {
        Param ([String]$Case, [String]$TestFileText)
        $Tests = Join-Path -Path $TestDrive -ChildPath ("OZO.Test.Runner." + $Case + "\Tests")
        $null = New-Item -ItemType Directory -Path (Join-Path -Path $Tests -ChildPath "Unit") -Force
        Copy-Item -LiteralPath $script:RunnerPath -Destination $Tests
        [System.IO.File]::WriteAllText((Join-Path -Path $Tests -ChildPath "Unit\Case.Tests.ps1"), $TestFileText, [System.Text.Encoding]::ASCII)
        $global:LASTEXITCODE = -999
        # Standard error is merged so a failure shows in the output; a 5.1 child's stderr can become an ErrorRecord, so keep the preference at Continue
        $ErrorActionPreference = "Continue"
        $Lines = @(& $script:Exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File (Join-Path -Path $Tests -ChildPath "Invoke-UnitTests.ps1") 2>&1 | ForEach-Object { [String]$_ })
        return [PSCustomObject]@{ Out = ($Lines -join "`n"); Code = $LASTEXITCODE }
    }
}

Describe "Invoke-UnitTests.ps1 exit code (1.0.3)" {
    It "exits 1, not the number of failures, when <Failures> tests fail" -ForEach @(
        @{ Failures = 3 }
        @{ Failures = 256 }
    ) {
        # 256 is the count a shell that keeps only the low eight bits of an exit code read as 0, when the runner exited with the count
        $Run = Invoke-RunnerCopy -Case ("Fail" + $Failures) -TestFileText ('Describe "OZO.Test.Runner" { It "fails <_>" -ForEach @(1..' + $Failures + ') { $_ | Should -Be 0 }; It "passes" { 1 | Should -Be 1 } }')
        # The child really ran the tests and counted the failures; it didn't stop for another reason, which would also exit 1
        ($Run.Out -replace '\x1b\[[0-9;]*m', '') | Should -Match ("Tests Passed: 1, Failed: " + $Failures + ", Skipped: 0,")
        $Run.Code | Should -Be 1
    }
    It "exits 1 when a test file can't be loaded, though no test failed" {
        $Run = Invoke-RunnerCopy -Case "Broken" -TestFileText 'throw "OZO.Test.Runner: this file fails to load"'
        $Run.Out | Should -Match "OZO\.Test\.Runner: this file fails to load"
        ($Run.Out -replace '\x1b\[[0-9;]*m', '') | Should -Match "Tests Passed: 0, Failed: 0, Skipped: 0,"
        $Run.Code | Should -Be 1
    }
    It "exits 0 when every test passes, and still 0 when one is skipped, with a warning that names it" {
        $Run = Invoke-RunnerCopy -Case "Pass" -TestFileText 'Describe "OZO.Test.Runner" { It "passes" { 1 | Should -Be 1 }; It "is skipped" { Set-ItResult -Skipped -Because "OZO.Test.Runner says so" } }'
        $Run.Out | Should -Match "Skipped: OZO\.Test\.Runner\.is skipped \(OZO\.Test\.Runner says so\)"
        ($Run.Out -replace '\x1b\[[0-9;]*m', '') | Should -Match "Tests Passed: 1, Failed: 0, Skipped: 1,"
        $Run.Code | Should -Be 0
    }
}
