import itertools,sys
M=open('mark.svg.tpl').read(); cnt=itertools.count()
def mark(): return M.replace('{ID}',str(next(cnt)))
tpl=open(sys.argv[1]).read()
while '{{MARK}}' in tpl: tpl=tpl.replace('{{MARK}}',mark(),1)
open(sys.argv[2],'w').write(tpl)
