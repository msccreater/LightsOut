class_name LightsOutSolver
extends RefCounted


# 5x5 棋盘，true=亮, false=灭
# 返回: 需要点击的坐标列表，若无解返回空数组
func solve(board: Array[int]) -> Array[Vector2i]:
	assert(board.size() == 25, "必须是 5x5 棋盘")
	
	# 高斯消元矩阵: 25行 x 26列(最后一列是常数项)
	var mat: Array[Array] = []
	
	# 构建增广矩阵
	for i in range(5):
		for j in range(5):
			var row: Array[int] = []
			var idx = i * 5 + j  # 当前方程对应的格子
			
			# 25个变量系数
			for vi in range(5):
				for vj in range(5):
					# 如果点击(vi,vj)会影响(i,j)，系数为1
					if affects(vi, vj, i, j):
						row.append(1)
					else:
						row.append(0)
			
			# 常数项: 需要把亮的灯变灭，所以是初始状态
			row.append(1 if board[idx] else 0)
			mat.append(row)
	
	# GF(2) 高斯消元
	return _gauss_elimination(mat)

# 判断点击 (ci,cj) 是否影响格子 (ti,tj)
func affects(ci: int, cj: int, ti: int, tj: int) -> bool:
	var di = abs(ci - ti)
	var dj = abs(cj - tj)
	# 同一个格子，或上下左右相邻
	return (di == 0 and dj == 0) or (di + dj == 1)

# GF(2) 高斯消元求解
func _gauss_elimination(mat: Array[Array]) -> Array[Vector2i]:
	var n = 25  # 变量数
	var row = 0
	
	# 前向消元
	for col in range(n):
		# 找主元
		var pivot = -1
		for r in range(row, n):
			if mat[r][col] == 1:
				pivot = r
				break
		
		if pivot == -1:
			continue  # 自由变量，继续下一列
		
		# 交换行
		if pivot != row:
			var tmp = mat[pivot]
			mat[pivot] = mat[row]
			mat[row] = tmp
		
		# 消去下方所有1
		for r in range(n):
			if r != row and mat[r][col] == 1:
				for c in range(n + 1):
					mat[r][c] = mat[r][c] ^ mat[row][c]  # GF(2) 减法 = 异或
		
		row += 1
	
	# 检查无解情况 (0 = 1)
	for r in range(n):
		var all_zero = true
		for c in range(n):
			if mat[r][c] == 1:
				all_zero = false
				break
		if all_zero and mat[r][n] == 1:
			return []  # 无解
	
	# 提取解
	var solution: Array[Vector2i] = []
	for i in range(n):
		var val = 0
		# 找到这一行对应的变量
		for c in range(n):
			if mat[i][c] == 1:
				val = mat[i][n]  # 常数项就是解
				if val == 1:
					solution.append(Vector2i(i / 5, i % 5))
				break
	
	return solution
