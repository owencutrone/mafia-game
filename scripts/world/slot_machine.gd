class_name SlotMachine
extends RefCounted
## "Lucky Horseshoe": the in-depth slot machine. 5 reels x 3 rows, 10 paylines, wilds,
## horseshoe scatters that award free spins at double pay, and a red/black gamble after a win.
## Pure rules, no money (Casino.slot_spin applies the money). Tuned to pay back about 94%.

const SYMS := ["Cherry", "Lemon", "Bell", "Bar", "Seven", "Ace", "Wild", "Horseshoe"]
const CHERRY := 0
const ACE := 5
const WILD := 6
const SCATTER := 7
const LINES := [[1, 1, 1, 1, 1], [0, 0, 0, 0, 0], [2, 2, 2, 2, 2], [0, 1, 2, 1, 0], [2, 1, 0, 1, 2],
	[0, 0, 1, 2, 2], [2, 2, 1, 0, 0], [1, 0, 0, 0, 1], [1, 2, 2, 2, 1], [0, 1, 1, 1, 0]]
## Pay for 3, 4, 5 of a kind, times the bet on one line.
const PAYS := [[4, 10, 30], [4, 10, 40], [8, 24, 100], [12, 45, 200], [25, 90, 500], [50, 250, 2500]]
const CHERRY_PAIR := 1               # two cherries from the left pay 1x
const SCATTER_PAY := [0, 0, 0, 2, 10, 50]   # times the TOTAL bet, by scatter count
const FREE_SPINS := [0, 0, 0, 8, 12, 20]
const FREE_MULT := 2
## Reel symbol weights: Cherry, Lemon, Bell, Bar, Seven, Ace, Wild, Horseshoe
const WEIGHTS := [
	[24, 22, 16, 10, 6, 2, 0, 3],
	[24, 22, 16, 10, 6, 2, 3, 3],
	[24, 22, 16, 10, 6, 2, 3, 3],
	[24, 22, 16, 10, 6, 2, 3, 3],
	[24, 22, 16, 10, 6, 2, 0, 3],
]
const COLORS := ["e0443a", "f2d34a", "e0a526", "d8d0b8", "ff4a3a", "7bd88f", "c05cff", "5fc8ff"]
const LABELS := ["CH", "LE", "BE", "BAR", "7", "A", "W", "HS"]


static func _sym(reel: int, rng: RandomNumberGenerator) -> int:
	var w: Array = WEIGHTS[reel]
	var total := 0
	for x in w:
		total += int(x)
	var r := rng.randi_range(1, total)
	for i in w.size():
		r -= int(w[i])
		if r <= 0:
			return i
	return 0

## grid[reel][row]
static func random_grid(rng: RandomNumberGenerator) -> Array:
	var g := []
	for reel in 5:
		g.append([_sym(reel, rng), _sym(reel, rng), _sym(reel, rng)])
	return g

## Score a grid. line_bet is the stake on each line; the total bet is line_bet * 10.
## Returns {wins: [{line, sym, count, pay}], line_total, scatters, scatter_pay, free, total, cells: [[reel,row]...]}
static func score(grid: Array, line_bet: int, mult := 1) -> Dictionary:
	var wins := []
	var cells := []
	var line_total := 0
	for li in LINES.size():
		var row: Array = LINES[li]
		var first: int = grid[0][row[0]]
		if first == SCATTER:
			continue
		var sym := first
		var run := 1
		for reel in range(1, 5):
			var s: int = grid[reel][row[reel]]
			if s == SCATTER:
				break
			if sym == WILD and s != WILD:
				sym = s
			elif s != sym and s != WILD:
				break
			run += 1
		if sym == WILD:
			sym = ACE
		var pay := 0
		if run >= 3:
			pay = int(PAYS[sym][run - 3]) * line_bet
		elif run == 2 and sym == CHERRY:
			pay = CHERRY_PAIR * line_bet
		if pay > 0:
			pay *= mult
			wins.append({"line": li, "sym": sym, "count": run, "pay": pay})
			line_total += pay
			for reel in run:
				cells.append([reel, row[reel]])
	var sc := 0
	for reel in 5:
		for row in 3:
			if grid[reel][row] == SCATTER:
				sc += 1
				cells.append([reel, row])
	sc = mini(sc, 5)
	var spay := int(SCATTER_PAY[sc]) * line_bet * 10 * mult
	return {"wins": wins, "line_total": line_total, "scatters": sc, "scatter_pay": spay,
		"free": int(FREE_SPINS[sc]), "total": line_total + spay, "cells": cells}

static func win_text(r: Dictionary) -> String:
	var parts := []
	for w in r.wins:
		parts.append("%d x %s (line %d) $%s" % [int(w.count), SYMS[int(w.sym)], int(w.line) + 1, Retro.fmt(int(w.pay))])
	if int(r.scatters) >= 3:
		parts.append("%d horseshoes: $%s and %d free spins!" % [int(r.scatters), Retro.fmt(int(r.scatter_pay)), int(r.free)])
	return ", ".join(parts)

## Simulate spins and return the average return per $1 total bet (free spins included).
static func simulate(spins: int, rng: RandomNumberGenerator) -> float:
	var paid := 0
	var stake := 0
	var free := 0
	for i in spins:
		var mult := 1
		if free > 0:
			free -= 1
			mult = FREE_MULT
		else:
			stake += 10
		var r := score(random_grid(rng), 1, mult)
		paid += int(r.total)
		free += int(r.free)
	return float(paid) / float(stake)
