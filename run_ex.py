import math
import json
import os
from datetime import datetime


def sine(x):
    return math.sin(x)


def we(line):
    return line


def me(val):
    return val


def to_js(obj):
    return json.dumps(obj, indent=2)


def repeaters(count=5):
    for i in range(1, count + 1):
        print(f"Repeater {i}")


def info():
    return {
        "time": datetime.now().isoformat(),
        "platform": os.name,
    }


def infograph(data):
    print(json.dumps(data, indent=2))


def emit_promotion(allowed=True):
    if allowed:
        print("Promotion emitted: followups allowed")
        return True
    print("Promotion blocked: followups not allowed")
    return False


def report_micronS_ticker(data):
    ticker_path = os.path.join(os.path.expanduser("~"), "micronS.ticker")
    with open(ticker_path, "w") as f:
        json.dump(data, f, indent=2)
    return ticker_path


def export_creation(output_exe="result.exe"):
    return os.path.join(os.getcwd(), output_exe)


def main():
    s = sine(1)
    m = me(s)
    line = we(m)
    js = to_js(line)

    repeaters()
    inf = info()
    infograph(inf)

    promotion = emit_promotion(True)

    ticker_data = {
        "time": datetime.now().isoformat(),
        "sine": s,
        "js": js,
        "promotion": promotion,
    }
    ticker_path = report_micronS_ticker(ticker_data)

    exe_path = export_creation("result.exe")

    if os.path.exists(".js"):
        print("MCP re-run from .js in wicked path: enabled")

    return {
        "sine": s,
        "me": m,
        "js": js,
        "info": inf,
        "promotion": promotion,
        "ticker_path": ticker_path,
        "exe_path": exe_path,
        "timestamp": datetime.now().isoformat(),
    }


if __name__ == "__main__":
    result = main()
    print(json.dumps(result, indent=2))
