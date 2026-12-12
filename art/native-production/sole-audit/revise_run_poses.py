"""Native frontal run support drawings only; side and flight keys untouched."""
from pathlib import Path
import json,re
ART=Path(__file__).resolve().parents[1]
HUMAN_COMPRESS=['.opPPo.','.pPPPo.','.pPPPPo','..pPPPo','..oTTTo','..TKBTo','.oTBTo.','oTBBTo.','.oooo..']
HUMAN_TOE=['.opPPo.','.pPPPo.','.pPPPo.','.oTTTo.','.oTBTo.','..ooo..']
HUMAN_UP_LAND=['.opPPo.','.pPpPo.','.oTTTo.','.TKBTo.','oTBBTo.','.oooo..']
ELF_COMPRESS=['.opPo..','.pPPPo.','.opPPo.','..pPPo.','..opPo.','..oTTTo','..TKBTo','.oTBTo.','oTBBTo.','.oooo..']
ELF_TOE=['.opPo..','.pPPPo.','.pPPo..','.opPo..','.oTTTo.','.oTBTo.','..ooo..']
ELF_UP_LAND=['.opPo..','.pPpPo.','.opPo..','.oTTTo.','.TKBTo.','oTBBTo.','.oooo..']
HUMAN_UP_AIR=['.opPPo.','.pPpPo.','.pPpPo.','.opPPo.','.oTTTo.','.oTKTo.','.oTBTo.','..ooo..']
ELF_UP_AIR=['.opPo..','.pPpPo.','.pPpo..','.opPo..','.opPo..','.oTTTo.','.oTKTo.','.oTBTo.','..ooo..']
FAR=str.maketrans(dict(zip('opPTBK','quvdDE')))
decoder=json.JSONDecoder()
for race in ('human','elf'):
    for direction in ('down','up'):
        path=ART/(('elf-' if race=='elf' else '')+f'run-{direction}.json')
        raw=path.read_bytes();text=raw.decode('utf8');data=json.loads(text)
        compress=HUMAN_COMPRESS if race=='human' else ELF_COMPRESS
        if direction=='up':
            compress=[s.replace('pPPPo','pPpPo').replace('pPPPPo','pPpPPo').replace('pPPPo','pPpPo').replace('pPPo.','pPpo.').replace('opPPo','opPpo') for s in compress]
        changes={1:compress}
        if direction=='down':changes[2]=HUMAN_TOE if race=='human' else ELF_TOE
        else:changes[0]=HUMAN_UP_LAND if race=='human' else ELF_UP_LAND
        targets={}
        for phase,rows in changes.items():
            rows=rows+['.......']*((12 if race=='human' else 13)-len(rows))
            assert len(rows)==(12 if race=='human' else 13) and all(len(s)==7 for s in rows)
            targets[(phase,'near_leg')]=rows
            targets[(phase+4,'far_leg')]=[s.translate(FAR) for s in rows]
        if direction=='up':
            # The returning foot approaches the new projected landing, rather
            # than jumping five pixels backward in depth on contact.
            rows=list(HUMAN_UP_AIR if race=='human' else ELF_UP_AIR)
            rows+=['.......']*((12 if race=='human' else 13)-len(rows))
            targets[(7,'near_leg')]=rows
            targets[(3,'far_leg')]=[s.translate(FAR) for s in rows]
        at=re.search(r'"phases":\s*\[',text).end();spans=[]
        for i in range(8):
            while text[at] in ' \r\n\t,':at+=1
            _,size=decoder.raw_decode(text[at:]);spans.append((at,at+size));at+=size
        replacements=[]
        for (phase,part),rows in targets.items():
            start,end=spans[phase]
            leg_at=start+re.search(r'"'+part+r'":\s*',text[start:end]).end()
            _,size=decoder.raw_decode(text[leg_at:]);leg_end=leg_at+size
            row_at=leg_at+re.search(r'"rows":\s*',text[leg_at:leg_end]).end()
            _,size=decoder.raw_decode(text[row_at:])
            replacements.append((row_at,row_at+size,json.dumps(rows)))
            data['phases'][phase][part]['rows']=rows
        for start,end,value in sorted(replacements,reverse=True):text=text[:start]+value+text[end:]
        assert json.loads(text)==data
        path.write_bytes(text.encode('utf8'))
        print('Native run support revised:',race,direction,len(targets),'leg grids; same origins, height, width, timing')
