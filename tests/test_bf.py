from contextlib import contextmanager
import ctypes
from ctypes import Array, byref, c_char, c_size_t, c_ubyte, c_uint8
from pathlib import Path
from typing import Self
import os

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


@contextmanager
def mock_stdin(data: bytes):
    r_fd, w_fd = os.pipe()
    saved_stdin = os.dup(0)
    try:
        os.write(w_fd, data)
        os.close(w_fd)
        os.dup2(r_fd, 0)
        os.close(r_fd)
        yield
    finally:
        os.dup2(saved_stdin, 0)
        os.close(saved_stdin)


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


@pytest.fixture
def read_byte(lib):
    fn = lib.read_byte

    # nofmt
    fn.argtypes = [
        ctypes.c_void_p,  # allocated
        ctypes.c_void_p,  # aligned
        ctypes.c_ssize_t,  # offset
        ctypes.c_ssize_t,  # size[0]
        ctypes.c_ssize_t,  # stride[0]
        c_size_t,  # ptr,
    ]
    fn.restype = None

    def wrapper(memref: MemRef1DI8, ptr: c_size_t):
        fn(
            memref.allocated,
            memref.aligned,
            memref.offset,
            memref.sizes[0],
            memref.strides[0],
            ptr,
        )

    return wrapper


@pytest.fixture
def write_byte(lib):
    fn = lib.write_byte
    fn.argtypes = [
        ctypes.c_void_p,  # allocated
        ctypes.c_void_p,  # aligned
        ctypes.c_ssize_t,  # offset
        ctypes.c_ssize_t,  # size[0]
        ctypes.c_ssize_t,  # stride[0]
        c_size_t,
    ]
    fn.restype = None

    def wrapper(memref: MemRef1DI8, ptr: c_size_t):
        fn(
            memref.allocated,
            memref.aligned,
            memref.offset,
            memref.sizes[0],
            memref.strides[0],
            ptr,
        )

    return wrapper


# ---- Tests


def test_inc_ptr(inc_ptr):
    assert inc_ptr(0) == 1
    assert inc_ptr(255) == 0


def test_dec_ptr(dec_ptr):
    assert dec_ptr(1) == 0
    assert dec_ptr(0) == 255


def test_write_byte(write_byte, empty_state, capfd: pytest.CaptureFixture):
    state, state_ref = empty_state
    state[0] = ord("A")

    write_byte(state_ref, 0)
    ctypes.CDLL(None).fflush(None)

    assert capfd.readouterr().out == "A"


def test_read_byte(read_byte, empty_state):
    state, state_ref = empty_state

    with mock_stdin(b"Z"):
        read_byte(state_ref, 0)

    assert state[0] == ord("Z")


def test_jmp_fwd(run, empty_state):

    state, state_ref = empty_state

    buf, ref = init_program(b"[+++]>-")

    run(byref(state_ref), byref(ref))

    assert state[0] == 0
    assert state[1] == 255


def test_loop(run, empty_state):

    state, state_ref = empty_state

    buf, ref = init_program(b"++[->++++[->+<]<]")

    run(byref(state_ref), byref(ref))

    assert state[2] == 8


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
