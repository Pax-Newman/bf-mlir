"""Simple script to demonstrate loading the DLL compiled from LLIR"""

import ctypes

module = ctypes.CDLL("bin/1/libsimple.so")

module.main.argtypes = []
module.main.restype = ctypes.c_int

print(module.main())
