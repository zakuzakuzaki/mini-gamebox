extends RefCounted

const ROUND_SIZE = 10
const LIMITS = [10, 20, 99]
var difficulty = 0
var operation = 0 # 0: mixed, 1: addition, 2: subtraction
var questions: Array[Dictionary] = []
var index = 0
var solved = false
var rng = RandomNumberGenerator.new()

func start(level: int, mode: int = 0) -> void:
	difficulty = clampi(level, 0, 2)
	operation = clampi(mode, 0, 2)
	questions.clear()
	index = 0
	solved = false
	var candidates: Array[Dictionary] = []
	for a in range(LIMITS[difficulty] + 1):
		for b in range(LIMITS[difficulty] + 1):
			# Hard questions always involve a two-digit operand.
			if difficulty == 2 and maxi(a, b) < 10: continue
			if operation != 2 and a + b <= LIMITS[difficulty]:
				candidates.append({"a": a, "b": b, "sign": "+", "answer": a + b})
			if operation != 1 and a >= b:
				candidates.append({"a": a, "b": b, "sign": "−", "answer": a - b})
	# Mixed rounds contain five of each operation, shuffled together.
	for i in ROUND_SIZE:
		var sign_text = "+" if operation == 1 or (operation == 0 and i < 5) else "−"
		var choices: Array[int] = []
		for j in candidates.size():
			if candidates[j].sign == sign_text: choices.append(j)
		var selected = choices[rng.randi_range(0, choices.size() - 1)]
		questions.append(candidates[selected])
		candidates.remove_at(selected)
	for i in range(questions.size() - 1, 0, -1):
		var j = rng.randi_range(0, i)
		var temp = questions[i]
		questions[i] = questions[j]
		questions[j] = temp

func current() -> Dictionary:
	return questions[index] if index < questions.size() else {}

func submit(value: int) -> bool:
	if solved or current().is_empty(): return false
	solved = value == current().answer
	return solved

func advance() -> bool:
	if not solved: return false
	index += 1
	solved = false
	return true

func finished() -> bool:
	return index == ROUND_SIZE
