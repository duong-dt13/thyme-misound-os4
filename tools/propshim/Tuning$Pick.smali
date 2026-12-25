.class public final Lcom/miui/misound/patch/Tuning$Pick;
.super Ljava/lang/Object;
.source "Tuning.java"
.implements Landroid/content/DialogInterface$OnClickListener;


# instance fields
.field private final mContext:Landroid/content/Context;


# direct methods
.method public constructor <init>(Landroid/content/Context;)V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    iput-object p1, p0, Lcom/miui/misound/patch/Tuning$Pick;->mContext:Landroid/content/Context;

    return-void
.end method


# virtual methods
.method public onClick(Landroid/content/DialogInterface;I)V
    .locals 2

    const-string v0, "TuningPatch"

    const-string v1, "Pick.onClick entered"

    invoke-static {v0, v1}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I

    iget-object v0, p0, Lcom/miui/misound/patch/Tuning$Pick;->mContext:Landroid/content/Context;

    invoke-static {v0, p2}, Lcom/miui/misound/patch/Tuning;->apply(Landroid/content/Context;I)V

    invoke-interface {p1}, Landroid/content/DialogInterface;->dismiss()V

    return-void
.end method
