#Requires -Version 7.0
<#
.SYNOPSIS
    Small read-only quiz for contain VM/container terms.
#>

[CmdletBinding()]
param(
    [switch]$Answers
)

Set-StrictMode -Version Latest

$questions = @(
    @{
        Prompt = 'Which contain level is WSL closest to in the current taxonomy?'
        Choices = @('0: process environment', '2: container/service boundary', '5: policy transport overlay')
        Answer = '2'
        Why = 'WSL gives a reusable Linux workspace boundary on Windows, so contain treats it as level 2.'
    },
    @{
        Prompt = 'Which command should show only engines available on the host by default?'
        Choices = @('contain list engine', 'contain list engine verbose', 'contain check --all')
        Answer = 'contain list engine'
        Why = 'The default list is user-facing. Verbose mode is for audit and planned/missing adapters.'
    },
    @{
        Prompt = 'What is the safe discovery order?'
        Choices = @('install first, scan later', 'breadth-first engines, then consented target scan', 'enter every target automatically')
        Answer = 'breadth-first engines, then consented target scan'
        Why = 'contain should expose existing powers first and ask before deeper target inspection or setup.'
    },
    @{
        Prompt = 'Which layer should install Docker or Podman without hiding the command from the user?'
        Choices = @('setup engine flow', 'status command', 'events viewer')
        Answer = 'setup engine flow'
        Why = 'Engine setup should explain the source, show the installer command, ask consent, then verify.'
    },
    @{
        Prompt = 'What does the lazy loader do?'
        Choices = @('mutates global PATH', 'defines contain for the current shell/profile', 'creates a VM')
        Answer = 'defines contain for the current shell/profile'
        Why = 'The lazy loader is the low-trust bootstrap: dot-source one inspectable file.'
    }
)

Write-Output 'contain VM terms quiz'
Write-Output ''

$score = 0
for ($i = 0; $i -lt $questions.Count; $i++) {
    $q = $questions[$i]
    Write-Output ("{0}. {1}" -f ($i + 1), $q.Prompt)
    foreach ($choice in $q.Choices) {
        Write-Output ("   - {0}" -f $choice)
    }

    if ($Answers) {
        Write-Output ("   answer: {0}" -f $q.Answer)
        Write-Output ("   why: {0}" -f $q.Why)
        Write-Output ''
        continue
    }

    $reply = Read-Host '   answer'
    if ($reply.Trim().ToLowerInvariant() -eq $q.Answer.ToLowerInvariant()) {
        Write-Output '   ok'
        $score++
    } else {
        Write-Output ("   answer: {0}" -f $q.Answer)
    }
    Write-Output ("   why: {0}" -f $q.Why)
    Write-Output ''
}

if (-not $Answers) {
    Write-Output ("score: {0}/{1}" -f $score, $questions.Count)
}
