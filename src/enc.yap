
// AMD x86-64 instruction encoding.
// only necessary encodings are implemented.

// - https://www.felixcloutier.com/x86/
// - https://intel.github.io/SDM/
// - https://wiki.osdev.org/X86-64_Instruction_Encoding

fn Enc::Addr(ctx)   
{
    put output = ctx.Ctx::Global::OUTPUT;
    put size   = Dyn::Size(output);
    return size + Config::LOAD_ADDR;
}

fn Enc::PushDyn(ctx, value, count)
{
    put output = ctx.Ctx::Global::OUTPUT;

    lab loop;
        Dyn::Push(output, value & 0xff);
        put value = value >> 8;
        put count = count - 1;
    jump loop ~ count;
}

fn Enc::Push8 (ctx, bytes) { Enc::PushDyn(ctx, bytes, 1); }
fn Enc::Push16(ctx, bytes) { Enc::PushDyn(ctx, bytes, 2); }
fn Enc::Push32(ctx, bytes) { Enc::PushDyn(ctx, bytes, 4); }
fn Enc::Push64(ctx, bytes) { Enc::PushDyn(ctx, bytes, 8); }


fn Enc::PatchDyn(ctx, addr, value, count)
{
    put vaddr = addr - Config::LOAD_ADDR;
    put output = ctx.Ctx::Global::OUTPUT;

    put i = 0;
    lab loop;
        put Dyn::Ptr(output).(vaddr + i) = value & 0xff;
        put value = value >> 8;
        put i = i + 1;
    jump loop ~ i < count;
}

fn Enc::Patch32(ctx, addr, value) { Enc::PatchDyn(ctx, addr, value, 4); }
fn Enc::Patch64(ctx, addr, value) { Enc::PatchDyn(ctx, addr, value, 8); }


seq Enc::Regs
{
    RAX, RCX, RDX, RBX, RSP, RBP, RSI, RDI,
    R8 , R9 , R10, R11, R12, R13, R14, R15,
}
seq Enc::Mode
{
    INDIR  = 0b00,
    DISP8  = 0b01,
    DISP32 = 0b10,
    NORMAL = 0b11,
}

// these displacement emitting functions
// are purely semantic.
fn Enc::Disp32(ctx, value) { Enc::Push32(ctx, value); }

fn Enc::OPERAND_SELECTOR_BYTE(ctx, setting, reg_a, reg_b)
{
    // MODRM and SIB use the same encoding scheme.
    // i have christen it the operand selector byte 

    put reg_a = reg_a & 0b111;
    put reg_b = reg_b & 0b111;

    put byte = (setting << 6) | (reg_a << 3) | reg_b;
    Enc::Push8(ctx, byte);
}

fn Enc::MODRM(ctx, mod, rm, reg) { Enc::OPERAND_SELECTOR_BYTE(ctx, mod, reg, rm); }
fn Enc::SIB  (ctx, s  , i , b  ) { Enc::OPERAND_SELECTOR_BYTE(ctx, s  , i  , b ); }
fn Enc::REX  (ctx, w, r, x, b) 
{
    Enc::Push8(ctx, 
        0x40 
        | ((w & 1) << 3)
        | ((r & 1) << 2)
        | ((x & 1) << 1)
        | ((b & 1)     )
    ); 
}

// REX.W is by far the most common register extend prefix.
// that's why it gets its own function.
fn Enc::REXW(ctx) { Enc::Push8(ctx, 0x48); }

fn Enc::MOV_R64_IMM64(ctx, reg, imm)
{
    Enc::REXW  (ctx);
    Enc::Push8 (ctx, 0xb8 + reg);
    put patch = Enc::Addr(ctx);
    Enc::Push64(ctx, imm);
    return patch;
}

fn Enc::MOV_R64_RM64(ctx, dst, src, mod)
{
    Enc::REX  (ctx, 1, dst >> 3, 0, src >> 3);
    Enc::Push8(ctx, 0x8b);
    Enc::MODRM(ctx, mod, src, dst);
}
fn Enc::MOV_RM64_R64(ctx, dst, src, mod)
{
    Enc::REX  (ctx, 1, src >> 3, 0, dst >> 3);
    Enc::Push8(ctx, 0x89);
    Enc::MODRM(ctx, mod, dst, src);
}

fn Enc::LEA_R64_RM64(ctx, dst, src, mod)
{
    Enc::REXW (ctx);
    Enc::Push8(ctx, 0x8d);
    Enc::MODRM(ctx, mod, src, dst);
}


fn Enc::SUB_RM64_IMM32(ctx, reg, imm)
{
    Enc::REXW  (ctx);
    Enc::Push8 (ctx, 0x81);
    Enc::MODRM (ctx, Enc::Mode::NORMAL, reg, 5);
    Enc::Push32(ctx, imm);
}


fn Enc::PUSH_R64(ctx, reg) { Enc::Push8(ctx, 0x50 + reg); }
fn Enc::POP_R64 (ctx, reg) { Enc::Push8(ctx, 0x58 + reg); }

fn Enc::LEAVE(ctx) { Enc::Push8(ctx, 0xc9); }
fn Enc::RET  (ctx) { Enc::Push8(ctx, 0xc3); }


fn Enc::FCRT_OP_REL32(ctx, op, rel32)
{
    Enc::Push8(ctx, op);
    put patch = Enc::Addr(ctx);
    Enc::Push32(ctx, rel32);
    return patch;
}
fn Enc::CALL_REL32(ctx, rel32) { return Enc::FCRT_OP_REL32(ctx, 0xe8, rel32); }
fn Enc::JUMP_REL32(ctx, rel32) { return Enc::FCRT_OP_REL32(ctx, 0xe9, rel32); }

seq Enc::JCC { JNZ = 0x85, }
fn  Enc::JCC_REL32(ctx, rel32, cc)
{
    Enc::Push8(ctx, 0x0f);
    Enc::Push8(ctx, cc);
    put patch = Enc::Addr(ctx);
    Enc::Push32(ctx, rel32);
    return patch;
}

fn Enc::TEST_RM64_R64(ctx, rm, reg, mod)
{
    Enc::REXW (ctx);
    Enc::Push8(ctx, 0x85);
    Enc::MODRM(ctx, mod, rm, reg);
}


seq Enc::ARITH { 
    ADD = 0x01, SUB = 0x29, 
    AND = 0x21, OR  = 0x09,
    XOR = 0x31,
}

fn Enc::ARITH_RM64_R64_NORMAL(ctx, op, rm, reg)
{
    Enc::REXW (ctx);
    Enc::Push8(ctx, op);
    Enc::MODRM(ctx, Enc::Mode::NORMAL, rm, reg);
}

fn Enc::ArithCommon(ctx, op)
{
    // common arithmetic operation
    // op rax, rbx
    Enc::ARITH_RM64_R64_NORMAL(
        ctx, op,
        Enc::Regs::RAX,
        Enc::Regs::RBX,
    );
}

seq Enc::SETCC
{
    EQ = 0x94, NQ = 0x95,
    LT = 0x92, GT = 0x97,
}

fn Enc::CompareCommon(ctx, cc)
{
    // cmp rax, rbx
    // set<cc> cl
    // movzx rax, cl

    Enc::REXW (ctx); Enc::Push8(ctx, 0x39);
    Enc::MODRM(ctx, Enc::Mode::NORMAL, Enc::Regs::RAX, Enc::Regs::RBX);

    Enc::Push8(ctx, 0xf);
    Enc::Push8(ctx, cc);
    Enc::MODRM(ctx, Enc::Mode::NORMAL, Enc::Regs::RCX, 0);

    Enc::REXW (ctx); Enc::Push8(ctx, 0xf); Enc::Push8(ctx, 0xb6);
    Enc::MODRM(ctx, Enc::Mode::NORMAL, Enc::Regs::RCX, Enc::Regs::RAX);
}


fn Enc::MUL(ctx, reg)
{
    Enc::REXW (ctx);
    Enc::Push8(ctx, 0xf7);
    Enc::MODRM(ctx, Enc::Mode::NORMAL, reg, 4);
}
fn Enc::DIV(ctx, reg)
{
    Enc::REXW (ctx);
    Enc::Push8(ctx, 0xf7);
    Enc::MODRM(ctx, Enc::Mode::NORMAL, reg, 6);
}

fn Enc::NEG(ctx, reg)
{
    Enc::REXW (ctx);
    Enc::Push8(ctx, 0xf7);
    Enc::MODRM(ctx, Enc::Mode::NORMAL, reg, 3);
}

seq Enc::SHIFT { SHR = 0x5, SHL = 0x4 }
fn Enc::SHIFT(ctx, reg, op)
{
    Enc::REXW (ctx);
    Enc::Push8(ctx, 0xd3);
    Enc::MODRM(ctx, Enc::Mode::NORMAL, reg, op);
}


fn Enc::SYSCALL(ctx)
{
    Enc::Push8(ctx, 0xf);
    Enc::Push8(ctx, 0x5);
}





//               --- WARNING ---
// nasty SSE2 vector instruction from here on out.

fn Enc::MOVQ_XMM_RM64_NORMAL(ctx, xmm, reg)
{
    Enc::Push8(ctx, 0x66); // mandatory vector prefix
    Enc::REXW (ctx);
    Enc::Push8(ctx, 0x0f);
    Enc::Push8(ctx, 0x6e);
    Enc::MODRM(ctx, Enc::Mode::NORMAL, reg, xmm);
}
fn Enc::MOVQ_RM64_XMM_NORMAL(ctx, reg, xmm)
{
    Enc::Push8(ctx, 0x66); // mandatory vector prefix
    Enc::REXW (ctx);
    Enc::Push8(ctx, 0x0f);
    Enc::Push8(ctx, 0x7e);
    Enc::MODRM(ctx, Enc::Mode::NORMAL, reg, xmm);
}

seq Enc::FLOAT_OP
{
    ADD = 0x58, SUB = 0x5c,
    MUL = 0x59, DIV = 0x5e,
}
fn Enc::FLOAT_OP_XMM_XMM_NORMAL(ctx, op, a, b)
{
    Enc::Push8(ctx, 0xf2);
    Enc::Push8(ctx, 0x0f);
    Enc::Push8(ctx, op  );
    Enc::MODRM(ctx, Enc::Mode::NORMAL, b, a);
}

seq Enc::CMPSD { LT = 0x1, GT = 0x6 }
fn Enc::CMPLTSD_NORMAL(ctx)
{
    Enc::FLOAT_OP_XMM_XMM_NORMAL(ctx, 0xc2, 0, 1);
    Enc::Push8                  (ctx, Enc::CMPSD::LT);
}
fn Enc::CMPGTSD_NORMAL(ctx)
{
    Enc::FLOAT_OP_XMM_XMM_NORMAL(ctx, 0xc2, 0, 1);
    Enc::Push8                  (ctx, Enc::CMPSD::GT);
}


fn Enc::MOD_NORMAL(ctx)
{
    // this is, unfortunately, rather complicated because 
    // SSE2 doesn't have a native floating point modulo.
    // this code right here, is probably the most,
    // niche and complicated in the entire compiler.
    //   a ~% b = a - (trunc(a / b) * b);

    //   0: 66 0f 28 d0        movapd xmm2,xmm0
    //   4: f2 0f 5e d1        divsd  xmm2,xmm1
    //   8: 66 0f 3a 0b d2 03  roundsd xmm2,xmm2, _MM_FROUND_TO_ZERO
    //   e: f2 0f 59 d1        mulsd  xmm2,xmm1
    //  12: f2 0f 5c c2        subsd  xmm0,xmm2
    //   (_MM_FROUND_TO_ZERO = 0x03)

    Enc::Push8(ctx, 0x66);
    Enc::Push8(ctx, 0x0f);
    Enc::Push8(ctx, 0x28);
    Enc::Push8(ctx, 0xd0);

    Enc::Push8(ctx, 0xf2);
    Enc::Push8(ctx, 0x0f);
    Enc::Push8(ctx, 0x5e);
    Enc::Push8(ctx, 0xd1);

    Enc::Push8(ctx, 0x66);
    Enc::Push8(ctx, 0x0f);
    Enc::Push8(ctx, 0x3a);
    Enc::Push8(ctx, 0x0b);
    Enc::Push8(ctx, 0xd2);
    Enc::Push8(ctx, 0x03);

    Enc::Push8(ctx, 0xf2);
    Enc::Push8(ctx, 0x0f);
    Enc::Push8(ctx, 0x59);
    Enc::Push8(ctx, 0xd1);

    Enc::Push8(ctx, 0xf2);
    Enc::Push8(ctx, 0x0f);
    Enc::Push8(ctx, 0x5c);
    Enc::Push8(ctx, 0xc2);
}



