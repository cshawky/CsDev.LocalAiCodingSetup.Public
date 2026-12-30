Attribute VB_Name = "CsDevPackageManager"
Option Explicit
' Read-only refresh. Requires Windows PowerShell 5.1 and 1-export-dev-packages.ps1.
' Import this module into CsDevPackageManager.xlsx, then Save As .xlsm.
Public Sub LoadCsDevPackages()
    Dim scriptPath As String, tempCsv As String, command As String
    Dim sh As Object, code As Long, sourceBook As Workbook, target As Worksheet
    Dim sourceSheet As Worksheet, rows As Long, cols As Long, failureText As String
    On Error GoTo Failed
    If Len(ThisWorkbook.Path) = 0 Then Err.Raise 5, , "Save the workbook alongside 1-export-dev-packages.ps1 first."
    scriptPath = ThisWorkbook.Path & Application.PathSeparator & "1-export-dev-packages.ps1"
    If Dir(scriptPath) = "" Then Err.Raise 53, , "Missing export script: " & scriptPath
    tempCsv = Environ$("TEMP") & Application.PathSeparator & "CsDevPackages-" & Format$(Now, "yyyymmddhhnnss") & ".csv"
    command = "powershell.exe -NoProfile -File " & QuoteArg(scriptPath) & " -OutputPath " & QuoteArg(tempCsv)
    Set sh = CreateObject("WScript.Shell")
    code = sh.Run(command, 0, True)
    If code <> 0 Then Err.Raise 5, , "PowerShell export failed, exit code " & code
    Application.ScreenUpdating = False
    Set target = ThisWorkbook.Worksheets("Packages")
    Set sourceBook = Workbooks.Open(Filename:=tempCsv, Local:=True)
    Set sourceSheet = sourceBook.Worksheets(1)
    rows = sourceSheet.UsedRange.Rows.Count
    cols = sourceSheet.UsedRange.Columns.Count
    target.Range("A2:K10000").ClearContents
    If rows > 1 Then target.Range("A2").Resize(rows - 1, cols).Value = sourceSheet.Range("A2").Resize(rows - 1, cols).Value
    sourceBook.Close SaveChanges:=False
    Set sourceBook = Nothing
    If Len(Dir(tempCsv)) > 0 Then Kill tempCsv
    target.Range("A1:K1").AutoFilter
    Application.ScreenUpdating = True
    MsgBox "Loaded " & CStr(rows - 1) & " merged packages. Order is read-only; edit PSD1 to change installation order.", vbInformation
    Exit Sub
Failed:
    failureText = Err.Description
    On Error Resume Next
    If Not sourceBook Is Nothing Then sourceBook.Close SaveChanges:=False
    If Len(tempCsv) > 0 Then If Len(Dir(tempCsv)) > 0 Then Kill tempCsv
    Application.ScreenUpdating = True
    MsgBox "Package refresh failed: " & failureText, vbExclamation
End Sub
Private Function QuoteArg(ByVal value As String) As String
    QuoteArg = Chr$(34) & Replace(value, Chr$(34), Chr$(34) & Chr$(34)) & Chr$(34)
End Function
