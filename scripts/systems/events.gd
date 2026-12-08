extends Node
## Sinais globais do jogo (avisos, falas, configurações).
signal toast(text: String, kind: String)
signal dialog(speaker: String, text: String)
signal settings_changed
