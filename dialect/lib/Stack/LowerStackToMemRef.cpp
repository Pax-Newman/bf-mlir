#include "Stack/StackDialect.h"
#include "Stack/StackOps.h"
#include "Stack/StackPasses.h"

#include "mlir/Dialect/Arith/IR/Arith.h"
#include "mlir/Dialect/Func/IR/FuncOps.h"
#include "mlir/Dialect/Func/Transforms/FuncConversions.h"
#include "mlir/Dialect/Index/IR/IndexDialect.h"
#include "mlir/Dialect/Index/IR/IndexOps.h"
#include "mlir/Dialect/MemRef/IR/MemRef.h"
#include "mlir/IR/BuiltinTypes.h"
#include "mlir/IR/DialectRegistry.h"
#include "mlir/IR/MLIRContext.h"
#include "mlir/IR/ValueRange.h"
#include "mlir/Pass/Pass.h"
#include "mlir/Pass/PassRegistry.h"
#include "mlir/Transforms/DialectConversion.h"
#include "llvm/Support/LogicalResult.h"
#include <memory>

namespace mlir::stack {

struct AllocLowering : public OpConversionPattern<AllocOp> {

    using OpConversionPattern::OpConversionPattern;

    LogicalResult
    matchAndRewrite(AllocOp op, OpAdaptor adaptor, ConversionPatternRewriter &rewriter) const override {
        Location loc = op.getLoc();

        auto memrefType =
            llvm::dyn_cast_or_null<MemRefType>(getTypeConverter()->convertType(op.getType()));

        if (!memrefType)
            return failure();

        Value alloc = memref::AllocOp::create(rewriter, loc, memrefType);
        Value c0 = index::ConstantOp::create(rewriter, loc, 0);
        Value c1 = index::ConstantOp::create(rewriter, loc, 1);

        memref::StoreOp::create(rewriter, loc, c1, alloc, ValueRange{c0});

        rewriter.replaceOp(op, alloc);
        return success();
    }
};

struct DeAllocLowering : OpConversionPattern<DeAllocOp> {

    using OpConversionPattern::OpConversionPattern;

    LogicalResult
    matchAndRewrite(DeAllocOp op, OpAdaptor adaptor, ConversionPatternRewriter &rewriter) const override {
        memref::DeallocOp::create(rewriter, op.getLoc(), adaptor.getStack());
        rewriter.eraseOp(op);

        return success();
    }
};

struct PushLowering : OpConversionPattern<PushOp> {

    using OpConversionPattern::OpConversionPattern;

    LogicalResult
    matchAndRewrite(PushOp op, OpAdaptor adaptor, ConversionPatternRewriter &rewriter) const override {
        Location loc = op.getLoc();

        Value stack = adaptor.getStack();

        // Load the stack pointer
        Value c0 = index::ConstantOp::create(rewriter, loc, 0);
        Value ptr = memref::LoadOp::create(rewriter, loc, stack, ValueRange{c0});

        // Push the value to the stack
        memref::StoreOp::create(rewriter, loc, adaptor.getValue(), stack, ValueRange{ptr});

        // TODO: Add bounds check here

        // Update the pointer to the next free position
        Value c1 = index::ConstantOp::create(rewriter, loc, 1);
        Value next_ptr = index::AddOp::create(rewriter, loc, ptr, c1);
        memref::StoreOp::create(rewriter, loc, next_ptr, stack, ValueRange{c0});

        rewriter.eraseOp(op);

        return success();
    }
};


struct PopLowering : OpConversionPattern<PopOp> {

    using OpConversionPattern::OpConversionPattern;

    LogicalResult
    matchAndRewrite(PopOp op, OpAdaptor adaptor, ConversionPatternRewriter &rewriter) const override {
        Location loc = op.getLoc();

        Value stack = adaptor.getStack();

        // Load the stack pointer
        Value c0 = index::ConstantOp::create(rewriter, loc, 0);
        Value ptr = memref::LoadOp::create(rewriter, loc, stack, ValueRange{c0});

        // TODO: Add bounds check here

        // Update the pointer so it points to the first value on the stack
        Value c1 = index::ConstantOp::create(rewriter, loc, 1);
        Value next_ptr = index::SubOp::create(rewriter, loc, ptr, c1);
        memref::StoreOp::create(rewriter, loc, next_ptr, stack, ValueRange{c0});

        // Pop the value from the stack
        Value value = memref::LoadOp::create(rewriter, loc, stack, ValueRange{next_ptr});

        rewriter.replaceOp(op, value);

        return success();
    }
};

struct LowerStackToMemRefPass : public PassWrapper<LowerStackToMemRefPass, OperationPass<ModuleOp>> {
    MLIR_DEFINE_EXPLICIT_INTERNAL_INLINE_TYPE_ID(LowerStackToMemRefPass)

    StringRef getArgument() const final { return "lower-stack-to-memref"; }

    StringRef getDescription() const final {
        return "Lower stack dialect ops to memref and index ops";
    }

    void getDependentDialects(DialectRegistry &registry) const override {
        registry.insert<memref::MemRefDialect, index::IndexDialect, arith::ArithDialect>();
    }

    void runOnOperation() override {
        MLIRContext *ctx = &getContext();

        TypeConverter typeConverter;
        // For all other types, do nothing
        typeConverter.addConversion([](Type type) { return type; });
        // For a stack type, convert it as such
        typeConverter.addConversion([](StackType type) -> std::optional<Type> {
            // If the inner element is not an index type, fail this conversion
            if (!type.getElementType().isIndex())
                return std::nullopt;

            // Add 1 to the capacity to give space for the pointer at idx 0
            return MemRefType::get({type.getCapacity() + 1}, type.getElementType());
        });

        ConversionTarget target(*ctx);
        // The stack dialect must be gone after this pass
        target.addIllegalDialect<StackDialect>();
        target.addLegalDialect<memref::MemRefDialect, index::IndexDialect, arith::ArithDialect>();

        // Ensure that our stack type gets converted when its part of a func op
        target.addDynamicallyLegalOp<func::FuncOp>([&](func::FuncOp op) {
            return typeConverter.isSignatureLegal(op.getFunctionType())
                && typeConverter.isLegal(&op.getBody());
        });
        target.addDynamicallyLegalOp<func::ReturnOp>([&](func::ReturnOp op) {
            return typeConverter.isLegal(op);
        });
        target.addDynamicallyLegalOp<func::CallOp>([&](func::CallOp op) {
            return typeConverter.isLegal(op);
        });

        // Register our lowering patterns
        RewritePatternSet patterns(ctx);
        patterns.add<AllocLowering, DeAllocLowering, PushLowering, PopLowering>(typeConverter, ctx);
        populateFunctionOpInterfaceTypeConversionPattern<func::FuncOp>(patterns, typeConverter);
        populateReturnOpTypeConversionPattern(patterns, typeConverter);
        populateCallOpTypeConversionPattern(patterns, typeConverter);

        // Run the conversion pass
        if (failed(applyPartialConversion(getOperation(), target, std::move(patterns))))
            signalPassFailure();
    }

};

std::unique_ptr<mlir::Pass> createLowerStackToMemRefPass() {
    return std::make_unique<LowerStackToMemRefPass>();
}

void registerStackPasses() {
    registerPass([]() -> std::unique_ptr<Pass> {
        return createLowerStackToMemRefPass();
    });
}

} // namespace mlir::stack
