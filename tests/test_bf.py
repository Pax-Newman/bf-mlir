from ctypes import c_size_t
import ctypes
from ctypes import c_char
from ctypes import byref
from ctypes import c_uint8
from ctypes import c_ubyte
from ctypes import Array
from pathlib import Path
import ctypes
from typing import Self

import pytest


# ---- Helpers


class MemRef1DI8(ctypes.Structure):
    _fields_ = [
        ("allocated", ctypes.c_void_p),
        ("aligned", ctypes.c_void_p),
        ("offset", ctypes.c_ssize_t),
        ("sizes", ctypes.c_ssize_t * 1),
        ("strides", ctypes.c_ssize_t * 1),
    ]

    @classmethod
    def new(cls, buffer, size) -> Self:

        address = ctypes.addressof(buffer)

        descriptor = cls()

        descriptor.allocated = address
        descriptor.aligned = address
        descriptor.offset = 0
        descriptor.sizes[0] = size
        descriptor.strides[0] = 1

        return descriptor


def init_program(program: bytes) -> (Array[c_char], MemRef1DI8):
    program_buffer = ctypes.create_string_buffer(program)
    program_ref = MemRef1DI8.new(program_buffer, len(program))

    return program_buffer, program_ref


# ---- Fixtures


@pytest.fixture
def empty_state() -> (Array[c_ubyte], MemRef1DI8):
    state = (c_uint8 * 256)()
    state_ref = MemRef1DI8.new(state, len(state))

    return state, state_ref


@pytest.fixture
def lib() -> ctypes.CDLL:

    dll_path = Path(__file__).parents[1] / "bin" / "bf.so"
    lib = ctypes.CDLL(dll_path)

    return lib


@pytest.fixture
def run(lib):
    fn = lib._mlir_ciface_run
    fn.argtypes = [
        ctypes.POINTER(MemRef1DI8),
        ctypes.POINTER(MemRef1DI8),
    ]
    fn.restype = None

    return fn


@pytest.fixture
def inc_ptr(lib):
    fn = lib.inc_ptr
    fn.argtypes = [c_size_t]
    fn.restype = c_size_t

    return fn


@pytest.fixture
def dec_ptr(lib):
    fn = lib.dec_ptr
    fn.argtypes = [c_size_t]
    fn.restype = c_size_t

    return fn


# ---- Tests


def test_inc_ptr(inc_ptr):
    assert inc_ptr(0) == 1
    assert inc_ptr(255) == 0


def test_dec_ptr(dec_ptr):
    assert dec_ptr(1) == 0
    assert dec_ptr(0) == 255


def test_increment(run, empty_state):

    state, state_ref = empty_state

    buf, ref = init_program(b"+++")

    run(byref(state_ref), byref(ref))

    assert state[0] == 3


def test_increment_w_modulo(run, empty_state):

    state, state_ref = empty_state

    buf, ref = init_program(bytes("+" * 255, encoding="utf-8"))

    run(byref(state_ref), byref(ref))

    assert state[0] == 255


def test_decrement(run, empty_state):

    state, state_ref = empty_state

    buf, ref = init_program(b"+++++---")

    run(byref(state_ref), byref(ref))

    assert state[0] == 2


def test_decrement_w_modulo(run, empty_state):

    state, state_ref = empty_state

    buf, ref = init_program(b"---")

    run(byref(state_ref), byref(ref))

    assert state[0] == 253


def test_shift_right(run, empty_state):
    state, state_ref = empty_state

    buf, ref = init_program(b">+")

    run(byref(state_ref), byref(ref))

    assert state[1] == 1


def test_shift_left(run, empty_state):
    state, state_ref = empty_state

    buf, ref = init_program(b"<+")

    run(byref(state_ref), byref(ref))

    assert state[-1] == 1
