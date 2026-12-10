$ErrorActionPreference = "Stop"

# ==========================================
# FIXED REPOSITORY
# ==========================================

$RemoteUrl = "https://github.com/ONEdart/git-history-lab.git"
$NewBranch = "empty-history-reset"

# ==========================================
# FIXED COMMIT DATE
# ==========================================

# 1 January 2027, 00:00:00 WIB (UTC+7)

$CommitDate = [DateTimeOffset]::new(
    2027,
    1,
    1,
    0,
    0,
    0,
    [TimeSpan]::FromHours(7)
)

$CommitTimestamp = $CommitDate.ToUnixTimeSeconds()
$CommitTimezone = $CommitDate.ToString("zzz").Replace(":", "")

$ExpectedCommitDate = "2027-01-01T00:00:00+07:00"

# ==========================================
# WORKING DIRECTORY
# ==========================================

$WorkingDir = Join-Path $env:USERPROFILE "git-history-lab"

Write-Host "Working directory: $WorkingDir"

# ==========================================
# CLONE OR VALIDATE REPOSITORY
# ==========================================

if (-not (Test-Path -LiteralPath $WorkingDir)) {

    Write-Host "Cloning $RemoteUrl ..."

    & git clone $RemoteUrl $WorkingDir

    if ($LASTEXITCODE -ne 0) {
        throw "Cannot clone repository."
    }

}
elseif (-not (Test-Path -LiteralPath (Join-Path $WorkingDir ".git"))) {

    throw "Working directory exists but is not a Git repository: $WorkingDir"

}

Set-Location -LiteralPath $WorkingDir

& git rev-parse --is-inside-work-tree | Out-Null

if ($LASTEXITCODE -ne 0) {
    throw "Working directory is not a Git repository."
}

# ==========================================
# CONFIGURE REMOTE
# ==========================================

$RemoteNames = @(& git remote)

if ($LASTEXITCODE -ne 0) {
    throw "Cannot inspect Git remotes."
}

if ($RemoteNames -contains "origin") {

    & git remote set-url origin $RemoteUrl

}
else {

    & git remote add origin $RemoteUrl

}

if ($LASTEXITCODE -ne 0) {
    throw "Cannot configure Git remote."
}

# ==========================================
# TEMPORARY FILES
# ==========================================

$TempRoot = [System.IO.Path]::GetTempPath()

$EmptyTreeFile = Join-Path $TempRoot (
    "git-empty-tree-" + [guid]::NewGuid().ToString("N")
)

$CommitObjectFile = Join-Path $TempRoot (
    "git-empty-commit-" + [guid]::NewGuid().ToString("N")
)

try {

    # ==========================================
    # PREPARE BRANCH
    # ==========================================

    # Detach from current branch.
    # Discard tracked modifications.

    & git switch --detach --discard-changes

    if ($LASTEXITCODE -ne 0) {
        throw "Cannot detach from current branch."
    }

    # ==========================================
    # REMOVE EXISTING LOCAL TARGET BRANCH
    # ==========================================

    & git show-ref --verify --quiet "refs/heads/$NewBranch"

    $RefExitCode = $LASTEXITCODE

    if ($RefExitCode -eq 0) {

        & git branch -D $NewBranch

        if ($LASTEXITCODE -ne 0) {
            throw "Cannot remove existing local target branch."
        }

    }
    elseif ($RefExitCode -ne 1) {

        throw "Cannot inspect target branch."

    }

    # ==========================================
    # CREATE ORPHAN BRANCH
    # ==========================================

    & git switch --orphan $NewBranch --discard-changes

    if ($LASTEXITCODE -ne 0) {
        throw "Cannot create orphan branch."
    }

    # ==========================================
    # REMOVE ALL TRACKED FILES
    # ==========================================

    & git rm -r -f --ignore-unmatch -- .

    if ($LASTEXITCODE -ne 0) {
        throw "Cannot remove tracked files."
    }

    # ==========================================
    # CREATE EMPTY TREE OBJECT
    # ==========================================

    [System.IO.File]::WriteAllBytes(
        $EmptyTreeFile,
        [byte[]]@()
    )

    $EmptyTreeOid = (
        & git hash-object -t tree -w $EmptyTreeFile
    ).Trim()

    if ($LASTEXITCODE -ne 0 -or
        [string]::IsNullOrWhiteSpace($EmptyTreeOid)) {

        throw "Cannot create empty Git tree."

    }

    # ==========================================
    # CREATE RAW COMMIT OBJECT
    # ==========================================

    # Author:
    # Name  = EMPTY
    # Email = EMPTY
    #
    # Committer:
    # Name  = EMPTY
    # Email = EMPTY
    #
    # No parent.
    # No commit message.
    # Empty tree.
    #
    # Author date    = 2027-01-01 00:00:00 +0700
    # Committer date = 2027-01-01 00:00:00 +0700

    $CommitContent = (
        "tree $EmptyTreeOid`n" +
        "author  <> $CommitTimestamp $CommitTimezone`n" +
        "committer  <> $CommitTimestamp $CommitTimezone`n" +
        "`n"
    )

    # UTF-8 without BOM.

    $Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

    [System.IO.File]::WriteAllText(
        $CommitObjectFile,
        $CommitContent,
        $Utf8NoBom
    )

    # ==========================================
    # WRITE RAW COMMIT OBJECT
    # ==========================================

    $CommitOid = (
        & git hash-object -t commit -w $CommitObjectFile
    ).Trim()

    if ($LASTEXITCODE -ne 0 -or
        [string]::IsNullOrWhiteSpace($CommitOid)) {

        throw "Cannot create empty root commit."

    }

    # ==========================================
    # VERIFY COMMIT OBJECT
    # ==========================================

    & git cat-file -e "${CommitOid}^{commit}"

    if ($LASTEXITCODE -ne 0) {
        throw "Generated commit object is invalid."
    }

    # ==========================================
    # ATTACH COMMIT TO ORPHAN BRANCH
    # ==========================================

    & git reset --hard $CommitOid

    if ($LASTEXITCODE -ne 0) {
        throw "Cannot attach empty commit to branch."
    }

    # ==========================================
    # VERIFY EMPTY TREE
    # ==========================================

    $VerifyTree = (
        & git rev-parse "${CommitOid}^{tree}"
    ).Trim()

    if ($LASTEXITCODE -ne 0 -or
        $VerifyTree -ne $EmptyTreeOid) {

        throw "Commit tree verification failed."

    }

    # ==========================================
    # VERIFY ROOT COMMIT
    # ==========================================

    $VerifyCommit = @(
        & git rev-list --parents -n 1 $CommitOid
    )

    if ($LASTEXITCODE -ne 0 -or
        $VerifyCommit.Count -ne 1) {

        throw "Commit is not a root commit."

    }

    # ==========================================
    # VERIFY AUTHOR DATE
    # ==========================================

    $VerifyAuthorDate = (
        & git show -s --format=%aI $CommitOid
    ).Trim()

    if ($LASTEXITCODE -ne 0 -or
        $VerifyAuthorDate -ne $ExpectedCommitDate) {

        throw "Author date verification failed."

    }

    # ==========================================
    # VERIFY COMMITTER DATE
    # ==========================================

    $VerifyCommitterDate = (
        & git show -s --format=%cI $CommitOid
    ).Trim()

    if ($LASTEXITCODE -ne 0 -or
        $VerifyCommitterDate -ne $ExpectedCommitDate) {

        throw "Committer date verification failed."

    }

    # ==========================================
    # VERIFY EMPTY WORKING TREE
    # ==========================================

    $TrackedFiles = @(
        & git ls-tree -r --name-only $CommitOid
    )

    if ($LASTEXITCODE -ne 0 -or
        $TrackedFiles.Count -ne 0) {

        throw "Commit contains tracked files."

    }

    # ==========================================
    # FORCE PUSH TO REMOTE MAIN
    # ==========================================

    Write-Host ""
    Write-Host "Pushing empty history to remote main ..."

    & git push --force origin "HEAD:refs/heads/main"

    if ($LASTEXITCODE -ne 0) {
        throw "Force push rejected. Check remote permissions or branch protection."
    }

    # ==========================================
    # RENAME LOCAL BRANCH
    # ==========================================

    & git branch -M main

    if ($LASTEXITCODE -ne 0) {
        throw "Cannot rename local branch to main."
    }

    # ==========================================
    # SYNCHRONIZE REMOTE TRACKING BRANCH
    # ==========================================

    & git fetch origin "+refs/heads/main:refs/remotes/origin/main"

    if ($LASTEXITCODE -ne 0) {
        throw "Cannot synchronize remote tracking branch."
    }

    & git branch --set-upstream-to=origin/main main

    if ($LASTEXITCODE -ne 0) {
        throw "Cannot configure upstream branch."
    }

    # ==========================================
    # VERIFY REMOTE COMMIT
    # ==========================================

    $RemoteCommitOid = (
        & git rev-parse refs/remotes/origin/main
    ).Trim()

    if ($LASTEXITCODE -ne 0 -or
        $RemoteCommitOid -ne $CommitOid) {

        throw "Remote commit verification failed."

    }

    # ==========================================
    # RESULT
    # ==========================================

    Write-Host ""
    Write-Host "=========================================="
    Write-Host " NEW EMPTY GIT HISTORY CREATED"
    Write-Host "=========================================="

    Write-Host "Repository       : $RemoteUrl"
    Write-Host "Branch           : main"
    Write-Host "Old main history : REPLACED"
    Write-Host "Tracked files    : 0"
    Write-Host "Root commits     : 1"
    Write-Host "Commit message   : EMPTY"
    Write-Host "Author name      : EMPTY"
    Write-Host "Author email     : EMPTY"
    Write-Host "Committer name   : EMPTY"
    Write-Host "Committer email  : EMPTY"
    Write-Host "Author date      : $VerifyAuthorDate"
    Write-Host "Committer date   : $VerifyCommitterDate"
    Write-Host "Commit hash      : $CommitOid"
    Write-Host "Remote verified  : YES"

    Write-Host "=========================================="
    Write-Host ""

    & git log -1 --format="Commit: %H%nMessage: <%s>%nAuthor: <%an> <%ae>%nAuthor date: %aI%nCommitter: <%cn> <%ce>%nCommitter date: %cI"

    if ($LASTEXITCODE -ne 0) {
        throw "Cannot display final commit."
    }

    Write-Host ""

}
finally {

    # ==========================================
    # CLEANUP TEMPORARY FILES
    # ==========================================

    if (Test-Path -LiteralPath $EmptyTreeFile) {

        Remove-Item -LiteralPath $EmptyTreeFile -Force

    }

    if (Test-Path -LiteralPath $CommitObjectFile) {

        Remove-Item -LiteralPath $CommitObjectFile -Force

    }

}
