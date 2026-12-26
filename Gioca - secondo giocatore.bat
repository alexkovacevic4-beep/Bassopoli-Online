@echo off
rem Apre un'altra finestra con nome e partite sue: serve per provare in due sullo stesso PC.
start "" "%~dp0motore\Godot_v4.8-stable_win64.exe" --path "%~dp0gioco" -- --posto=2
