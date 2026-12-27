// Read the XKB compiler's symbolic representation. Never capture live keystrokes.
function groups(source) {
    const names=[]
    const re=/^\s*name\[(?:Group)?(\d+)\]\s*=\s*"([^"]+)"/gmi
    let m
    while ((m=re.exec(source))) names[Number(m[1])-1]=m[2]
    return names
}

function letters(source,header,index) {
    const unicode=new Map()
    const codes=/^#define XKB_KEY_(\w+)\s+0x\w+\s+\/\*\s*\(?U\+([0-9a-f]{4,6})/gmi
    let m
    while ((m=codes.exec(header))) unicode.set(m[1],parseInt(m[2],16))
    function glyph(name) {
        if (!name || name==="NoSymbol" || name==="VoidSymbol") return ""
        if (name.length===1) return name
        const n=/^U[0-9a-f]{4,6}$/i.test(name) ? parseInt(name.slice(1),16) : unicode.get(name)
        return n && n<=0x10ffff ? String.fromCodePoint(n) : "·"
    }
    const keys=/key\s+<(A[BCDE]\d\d|TLDE|BKSL)>\s*\{([^}]+)\}/g
    const result={}
    while ((m=keys.exec(source))) {
        const byGroup=new RegExp("symbols\\[(?:Group)?"+(index+1)+"\\]\\s*=\\s*\\[([^\\]]+)\\]","i")
        const labels=byGroup.exec(m[2]) || /(?:^|=)\s*\[([^\]]+)\]/.exec(m[2])
        if (labels) result[m[1]]=labels[1].split(",").slice(0,2).map(s=>glyph(s.trim()))
    }
    return result
}
