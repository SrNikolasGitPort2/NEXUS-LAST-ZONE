extends Node
## Máquina de estados do fluxo do jogo.

signal state_changed(previous: State, current: State)

enum State { BOOT, MENU, LOBBY, MATCH, RESULTS }

const ALLOWED := {
	State.BOOT: [State.MENU],
	State.MENU: [State.LOBBY],
	State.LOBBY: [State.MATCH, State.MENU],
	State.MATCH: [State.RESULTS],
	State.RESULTS: [State.LOBBY, State.MENU],
}

var current: State = State.BOOT
var difficulty := 1  # 0 fácil, 1 normal, 2 difícil
var team_size := 1


func change_to(next: State) -> bool:
	if next not in ALLOWED[current]:
		return false
	var previous := current
	current = next
	state_changed.emit(previous, current)
	return true
