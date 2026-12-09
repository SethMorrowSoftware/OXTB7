#!/usr/bin/env python3
"""Mini-gyp: evaluate LiveCode gyp files for mac/ppc and emit flattened
per-target build settings as JSON. Handles: includes, variables (<(), <@(),
>(), <@!, <!()), conditions, sources/ exclude regex, key! removals,
direct_dependent_settings / all_dependent_settings / export_dependent_settings
propagation, target_conditions."""
import re, sys, os, json, subprocess, copy

ROOT = sys.argv[1] if len(sys.argv) > 1 else '/home/user/CascadeProjects/Livecode-Community-7.4.1'
BASE_VARS = {
    'OS': 'mac', 'target_arch': 'ppc', 'host_arch': 'ppc',
    'target_sdk': 'macosx10.4', 'host_sdk': 'macosx',
    'mobile': 0, 'server_mode': 0, 'silence_warnings': 1,
    'toolset': 'target', 'host_os': 'mac',
    'DEPTH': '.', 'src_top_dir': '.', 'src_top_dir_abs': ROOT,
    'SHARED_INTERMEDIATE_DIR': '<(PRODUCT_DIR)/gen',
    'INTERMEDIATE_DIR': '<(PRODUCT_DIR)/gen',
    'PRODUCT_DIR': 'out',
    'perl': ['perl'], 'perfect_path': '<(PRODUCT_DIR)/gen/perfect',
    'quicktime_sdk': '', 'app_bundle_suffix': '.app',
    'exe_suffix': '', 'lib_suffix': '.dylib', 'ext_suffix': '.so',
    'ext_bundle_suffix': '.bundle', 'debug_info_suffix': '.dSYM',
}

def strip_comments(text):
    out = []
    for line in text.split('\n'):
        # strip # comment only outside quotes - crude but works for these files
        res, inq, qc, i = [], False, '', 0
        while i < len(line):
            c = line[i]
            if inq:
                res.append(c)
                if c == '\\' and i + 1 < len(line):
                    res.append(line[i+1]); i += 2; continue
                if c == qc: inq = False
            else:
                if c in "'\"": inq, qc = True, c
                elif c == '#': break
                res.append(c)
            i += 1
        out.append(''.join(res))
    return '\n'.join(out)

def load_file(path):
    with open(path) as f:
        text = strip_comments(f.read())
    return eval(text, {'true': True, 'false': False, 'null': None, 'True': True, 'False': False, 'None': None})

# ---- variable expansion -------------------------------------------------
VAR_RE = re.compile(r'<[@!]?\(([^)]*)\)')

def make_varenv(vars_):
    env = {}
    for k, v in vars_.items():
        if isinstance(v, str):
            env[k] = v
        elif isinstance(v, (int, float)):
            env[k] = v
        elif isinstance(v, list):
            env[k] = ' '.join(str(x) for x in v)
        elif isinstance(v, dict):
            env[k] = ''
        else:
            env[k] = v
    return env

def expand_str(s, vars_):
    """Expand <(v), >(v), <@(v) (join with space), <!() (run shell -> stdout)."""
    prev = None
    depth = 0
    while prev != s and depth < 20:
        prev = s; depth += 1
        def rep(m):
            raw = m.group(0); name = m.group(1)
            if raw.startswith('<!@') or raw.startswith('<!'):
                cmd = expand_str(name, vars_)
                try:
                    return subprocess.check_output(cmd, shell=True, cwd=ROOT).decode().strip()
                except Exception:
                    return ''
            if raw.startswith('<@') or raw.startswith('>@'):
                v = vars_.get(name, '')
                if isinstance(v, list): return ' '.join(str(x) for x in v)
                return str(v)
            if raw.startswith('>'):
                return str(vars_.get(name, ''))
            v = vars_.get(name, '')
            if isinstance(v, list): return ' '.join(str(x) for x in v)
            if isinstance(v, dict): return ''
            return str(v)
        s = VAR_RE.sub(rep, s)
        s = re.sub(r'>\(([^)]*)\)', lambda m: str(vars_.get(m.group(1), '')), s)
    return s

def eval_cond(cond, vars_):
    expr = expand_str(cond, vars_)
    expr = expr.replace('&&', ' and ').replace('||', ' or ')
    expr = re.sub(r'!(?!=)', ' not ', expr)
    class Env(dict):
        def __missing__(self, k): return 0
    env = Env(vars_)
    env.update({'OS': vars_.get('OS','mac')})
    try:
        return eval(expr, {'__builtins__': {}}, env)
    except Exception:
        return False

def merge(dst, src):
    """Merge src dict into dst with gyp semantics."""
    for k, v in src.items():
        if k in ('conditions', 'target_conditions'):
            dst.setdefault(k, []).extend(v)
            continue
        if k.endswith('/') or k.endswith('!'):
            # defer: accumulate ops, apply at flatten time
            dst.setdefault(k, [])
            if isinstance(dst[k], list) and isinstance(v, list):
                dst[k] = dst[k] + v
            else:
                dst[k] = v
            continue
        if k.endswith('+'):
            base = k[:-1]
            dst.setdefault(base, [])
            dst[base] = dst[base] + v if isinstance(dst[base], list) else v
            continue
        if k.endswith('='):
            dst[k[:-1]] = v
            continue
        if isinstance(v, dict) and isinstance(dst.get(k), dict):
            merge(dst[k], v)
        elif isinstance(v, list) and isinstance(dst.get(k), list):
            dst[k] = dst[k] + v
        else:
            dst[k] = copy.deepcopy(v) if isinstance(v, (dict, list)) else v
    return dst

def apply_conditions(d, vars_, key='conditions', skip=()):
    """Recursively evaluate 'conditions' lists inside dict d.
    `skip` names dict keys whose contents are not descended into."""
    while isinstance(d.get(key), list) and d[key]:
        conds = d.pop(key)
        for item in conds:
            if isinstance(item, list) and isinstance(item[0], str):
                if eval_cond(item[0], vars_):
                    merge(d, item[1])
                elif len(item) > 2:
                    merge(d, item[2])
    for k, v in list(d.items()):
        if k in skip: continue
        if isinstance(v, dict):
            apply_conditions(v, vars_)
        elif isinstance(v, list):
            for el in v:
                if isinstance(el, dict):
                    apply_conditions(el, vars_)
    return d

class GypFile:
    cache = {}
    def __init__(self, path):
        self.path = path
        self.dir = os.path.dirname(path)
        self.raw = None
    def load(self):
        if self.path in GypFile.cache: return GypFile.cache[self.path]
        d = load_file(self.path)
        GypFile.cache[self.path] = d
        base = {}
        for inc in d.get('includes', []):
            ip = os.path.normpath(os.path.join(self.dir, inc))
            idata = GypFile(ip).load()
            base = merge(base, copy.deepcopy(idata))
        d.pop('includes', None)
        base = merge(base, d)
        GypFile.cache[self.path] = base
        return base

def flatten_target(target, filevars):
    """Apply target-level includes, vars, conditions -> flat dict."""
    t = {}
    for inc in target.pop('includes', []):
        # includes are relative to the gyp dir of the file containing them
        ip = os.path.normpath(os.path.join(target.get('_dir','.'), inc))
        idata = load_file(ip)
        merge(t, copy.deepcopy(idata))
    merge(t, target)
    vars_ = dict(filevars)
    vars_.update(make_varenv(t.get('variables', {})))
    tvars = {}
    if isinstance(t.get('variables'), dict):
        for k, v in t['variables'].items():
            tvars[k] = v
    vars_.update({k: (v if not isinstance(v, dict) else '') for k, v in tvars.items()})
    vars_['_type'] = t.get('type', '')
    vars_['_mac_bundle'] = t.get('mac_bundle', 0)
    apply_conditions(t, vars_)
    # re-collect target vars possibly set by conditions
    if isinstance(t.get('variables'), dict):
        for k, v in t['variables'].items():
            if not isinstance(v, dict):
                vars_[k] = v if not isinstance(v, list) else v
    apply_conditions(t, vars_)  # second pass for conditions gated on vars set by conditions
    # apply deferred list ops: 'key/' regex ops then 'key!' removals.
    # Expand <@()> placeholders first so regex/removal sees real filenames.
    for k in [k for k in t if k.endswith('/')]:
        base = k[:-1]
        cur = flatten_list(t.get(base, []), vars_)
        excluded = []
        for op in t[k]:
            if op[0] == 'exclude':
                keep, drop = [], []
                for x in cur:
                    (drop if re.search(op[1], str(x)) else keep).append(x)
                cur, excluded = keep, excluded + drop
            elif op[0] == 'include':
                back = [x for x in excluded if re.search(op[1], str(x))]
                cur = cur + back
        t[base] = cur
        del t[k]
    for k in [k for k in t if k.endswith('!')]:
        base = k[:-1]
        cur = flatten_list(t.get(base, []), vars_)
        rm = set(flatten_list(t[k], vars_))
        t[base] = [x for x in cur if x not in rm]
        del t[k]
    return t, vars_

def expand_val(v, vars_):
    if isinstance(v, str): return expand_str(v, vars_)
    if isinstance(v, list): return [expand_val(x, vars_) for x in v]
    if isinstance(v, dict): return {k: expand_val(x, vars_) for k, x in v.items()}
    return v

def flatten_list(lst, vars_):
    out = []
    for x in lst:
        if isinstance(x, str) and (x.startswith('<@(') or x.startswith('>@(')):
            name = x[3:-1]
            v = vars_.get(name, [])
            out.extend(v if isinstance(v, list) else [v])
        elif isinstance(x, str):
            out.append(expand_str(x, vars_))
        else:
            out.append(x)
    return out

def main():
    targets = {}
    files = sys.argv[2:]
    for f in files:
        path = f if f.startswith('/') else os.path.join(ROOT, f)
        data = GypFile(path).load()
        filevars = dict(BASE_VARS)
        def collect_vars(vblock):
            if not isinstance(vblock, dict): return
            vblock = copy.deepcopy(vblock)
            apply_conditions(vblock, filevars)
            for k, v in vblock.items():
                if k == 'conditions': continue
                if isinstance(v, dict):
                    v2 = copy.deepcopy(v)
                    apply_conditions(v2, filevars)
                    filevars[k] = v2
                else:
                    filevars[k] = expand_val(v, filevars)
        collect_vars(data.get('variables'))
        apply_conditions(data, filevars, skip=('targets', 'target_defaults'))
        collect_vars(data.get('variables'))
        tdefs = copy.deepcopy(data.get('target_defaults', {}))
        for raw_t in data.get('targets', []):
            if not isinstance(raw_t, dict) or 'target_name' not in raw_t:
                continue
            raw_t = copy.deepcopy(raw_t)
            raw_t['_dir'] = os.path.dirname(path)
            merged = copy.deepcopy(tdefs)
            merge(merged, raw_t)
            t, tvars = flatten_target(merged, filevars)
            name = t['target_name']
            srcs = flatten_list(t.get('sources', []), tvars)
            incs = flatten_list(t.get('include_dirs', []), tvars)
            defs = flatten_list(t.get('defines', []), tvars)
            libs = flatten_list(t.get('libraries', []), tvars)
            ls = t.get('link_settings', {})
            if isinstance(ls, dict):
                libs += flatten_list(ls.get('libraries', []), tvars)
            ldflags = flatten_list(t.get('ldflags', []), tvars)
            xs = t.get('xcode_settings', {})
            deps = flatten_list(t.get('dependencies', []), tvars)
            res = flatten_list(t.get('mac_bundle_resources', []), tvars)
            # dependent settings (to propagate)
            dep_settings = {}
            for dk in ('direct_dependent_settings', 'all_dependent_settings', 'export_dependent_settings'):
                if isinstance(t.get(dk), dict):
                    dd = copy.deepcopy(t[dk]); apply_conditions(dd, tvars)
                    dep_settings[dk] = {
                        'include_dirs': flatten_list(dd.get('include_dirs', []), tvars),
                        'defines': flatten_list(dd.get('defines', []), tvars),
                        'libraries': flatten_list(dd.get('libraries', []), tvars),
                        'variables': dd.get('variables', {}),
                    }
            targets[name] = {
                'file': os.path.relpath(path, ROOT), 'dir': raw_t['_dir'] and os.path.relpath(raw_t['_dir'], ROOT) or '.',
                'type': t.get('type'), 'product_name': expand_val(t.get('product_name', name), tvars),
                'product_extension': t.get('product_extension'),
                'mac_bundle': t.get('mac_bundle', 0),
                'sources': srcs, 'include_dirs': incs, 'defines': defs,
                'libraries': libs, 'ldflags': ldflags,
                'mac_bundle_resources': res,
                'dependencies': deps, 'dep_settings': dep_settings,
                'actions': t.get('actions', []), 'copies': t.get('copies', []),
                'OTHER_LDFLAGS': (xs.get('OTHER_LDFLAGS', []) if isinstance(xs, dict) else []),
            }
    json.dump(targets, sys.stdout, indent=1)

if __name__ == '__main__':
    main()
