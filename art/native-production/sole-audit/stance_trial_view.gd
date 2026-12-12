extends "res://scripts/player_view.gd"
## Isolated trial only; production PlayerView and its eight-key bank are untouched.
func _frame_col()->int:
 if moving:return 2+mini(15,int(_native_phase*16.0))
 return int(t*2.0)%2
