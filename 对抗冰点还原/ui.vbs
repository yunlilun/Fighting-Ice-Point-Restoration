' ui.vbs —— 可选 UI 助手，缺失时 main.cmd 自动降级
Option Explicit
Dim a, c
Set a = WScript.Arguments
If a.Count = 0 Then WScript.Quit 1
c = LCase(a(0))

Select Case c
    Case "msg"
        If a.Count >= 3 Then MsgBox a(1), vbInformation, a(2)
        WScript.Quit 0

    Case "err"
        If a.Count >= 3 Then MsgBox a(1), vbCritical, a(2)
        WScript.Quit 0

    Case "ask"
        If a.Count < 3 Then WScript.Quit 1
        If MsgBox(a(1), vbYesNo + vbQuestion, a(2)) = vbYes Then
            WScript.Quit 0
        Else
            WScript.Quit 1
        End If

    Case "pick_lang"
        Dim fso, folder, f, i, r, names, paths
        Set fso = CreateObject("Scripting.FileSystemObject")
        Set folder = fso.GetFolder(a(1))
        names = ""
        paths = ""
        i = 0
        For Each f In folder.Files
            If LCase(fso.GetExtensionName(f.Name)) = "dat" Then
                i = i + 1
                names = names & i & ". " & fso.GetBaseName(f.Name) & vbCrLf
                paths = paths & i & "=" & fso.GetBaseName(f.Name) & "|"
            End If
        Next
        If i = 0 Then WScript.Quit 1
        r = InputBox("请选择语言 / Select language：" & vbCrLf & vbCrLf & names, "Language", "1")
        If r = "" Then WScript.Quit 1
        Dim arr, pair, parts
        arr = Split(paths, "|")
        For i = 0 To UBound(arr) - 1
            parts = Split(arr(i), "=")
            If parts(0) = Trim(r) Then
                WScript.Echo parts(1)
                WScript.Quit 0
            End If
        Next
        WScript.Quit 1
End Select