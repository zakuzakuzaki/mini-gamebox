extends RefCounted

# Add one entry and a self-contained scene to register another game.
const GAMES = [
	{"title": "よこっと！ ボールよけ", "subtitle": "5列を よこ跳び！ ボールを よけよう", "icon": "← ● →", "scene": "res://scenes/games/side_step/side_step.tscn"},
	{"title": "ぴょんぴょん ぼうけん", "subtitle": "ジャンプして ちかを たんけん！", "icon": "→ ？ ↓", "scene": "res://scenes/games/jump_runner/jump_runner.tscn"},
	{"title": "さんすう ぼうけん", "subtitle": "たしざん・ひきざんに ちょうせん！", "icon": "1 ＋ 2", "scene": "res://scenes/games/arithmetic/arithmetic.tscn"},
	{"title": "ことばタッチ", "subtitle": "もじを タッチして ことばを つくろう", "icon": "あ ア ♪", "scene": "res://scenes/games/kotoba_touch/kotoba_touch.tscn"},
	{"title": "マインスイーパー", "subtitle": "あんぜんな マスを さがそう", "icon": "1　2　3", "scene": "res://scenes/games/minesweeper/minesweeper.tscn"},
	{"title": "ごもくならべ", "subtitle": "ふたりで いしを ならべよう", "scene": "res://scenes/games/gomoku/gomoku.tscn"},
	{"title": "まるばつゲーム", "subtitle": "ふたりで みっつ ならべよう", "icon": "○ × ○", "scene": "res://scenes/games/tic_tac_toe/tic_tac_toe.tscn"},
]
