#!/usr/bin/python3

import random
import os

output = []
output.append('use "lib/chunk.yap"')
output.append('use "lib/uprint.yap"')
output.append('fn main() {')

max_width = 20
op_count  = 200000
lifetime_range = [1, 1000]

dt2bt = {}
for t in range(op_count):

	# alpha
	lt = random.randint(*lifetime_range)
	dt = t + lt
	width    = random.randint(0, max_width)
	size     = 1 << width
	output.append(f"put var_{t} = Chunk::New({size});")
	dt2bt[dt] = t

	# kai omega
	if t in dt2bt:
		index = dt2bt[t]
		output.append(f"Chunk::Void(var_{index});")

	# report percentage
	if t % (op_count / 100) == 0:
		perc_float = (t / op_count) * 100
		perc_str   = f"{perc_float}%"

		output.append(f'Uprint::Print("{perc_str}\\n");\n')
		print(perc_str)

output.append("}\n")

with open("/tmp/fuzz.yap", 'w') as f:
	f.write('\n'.join(output))

print("--- fuzz gen done ---")
os.system("./yascl /tmp/fuzz.yap")



