.class public final Lcom/miui/misound/patch/Tuning;
.super Ljava/lang/Object;
.source "Tuning.java"


# direct methods
.method public constructor <init>()V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    return-void
.end method

.method public static apply(Landroid/content/Context;I)V
    .locals 5

    const-string v0, "TuningPatch"

    const-string v1, "apply() entered"

    invoke-static {v0, v1}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I

    # save-only: store the choice; init applies the calfiles at next boot
    # (persist prop loads before the audio HAL starts). Fully guarded -
    # this method can never crash the app.
    const/4 v4, 0x0

    :try_start_set
    const-string v0, "persist.audio.thyme_tuning"

    invoke-static {p1}, Ljava/lang/String;->valueOf(I)Ljava/lang/String;

    move-result-object v1

    invoke-static {v0, v1}, Lcom/miui/misound/patch/PropShim;->set(Ljava/lang/String;Ljava/lang/String;)V

    invoke-static {v0}, Lcom/miui/misound/patch/PropShim;->get(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v2

    if-eqz v2, :cond_set_done

    invoke-virtual {v2, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v3

    if-eqz v3, :cond_set_done

    const/4 v4, 0x1

    :cond_set_done
    :try_end_set
    .catch Ljava/lang/Throwable; {:try_start_set .. :try_end_set} :catch_set

    goto :goto_after_set

    :catch_set
    move-exception v0

    :goto_after_set
    if-eqz v4, :cond_fail

    const-string v3, "Saved - reboot to apply"

    goto :goto_toast

    :cond_fail
    const-string v3, "Could not save tuning"

    :goto_toast
    const/4 v4, 0x1

    const-string v1, "TuningPatch"

    const-string v2, "apply(): showing toast"

    invoke-static {v1, v2}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I

    invoke-static {p0, v3, v4}, Landroid/widget/Toast;->makeText(Landroid/content/Context;Ljava/lang/CharSequence;I)Landroid/widget/Toast;

    move-result-object v0

    invoke-virtual {v0}, Landroid/widget/Toast;->show()V

    const-string v1, "TuningPatch"

    const-string v2, "apply(): done"

    invoke-static {v1, v2}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I

    return-void
.end method

.method public static currentIndex()I
    .locals 2

    const-string v0, "persist.audio.thyme_tuning"

    invoke-static {v0}, Lcom/miui/misound/patch/PropShim;->get(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    if-eqz v0, :cond_tt_done

    const-string v1, "0"

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :cond_tt_not0

    const/4 v0, 0x0

    return v0

    :cond_tt_not0
    const-string v1, "1"

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :cond_tt_not1

    const/4 v0, 0x1

    return v0

    :cond_tt_not1
    const-string v1, "2"

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :cond_tt_done

    const/4 v0, 0x2

    return v0

    :cond_tt_done
    const-string v0, "persist.vendor.audio.calfile0"

    invoke-static {v0}, Lcom/miui/misound/patch/PropShim;->get(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    if-eqz v0, :cond_stock

    const-string v1, "TutuM1203"

    invoke-virtual {v0, v1}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v1

    if-eqz v1, :cond_not0

    const/4 v0, 0x0

    return v0

    :cond_not0
    const-string v1, "TutuM1207"

    invoke-virtual {v0, v1}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v1

    if-eqz v1, :cond_stock

    const/4 v0, 0x1

    return v0

    :cond_stock
    const/4 v0, 0x2

    return v0
.end method

.method public static currentSummary()Ljava/lang/String;
    .locals 2

    const-string v0, "persist.audio.thyme_tuning"

    invoke-static {v0}, Lcom/miui/misound/patch/PropShim;->get(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    if-eqz v0, :cond_cs_done

    const-string v1, "0"

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :cond_cs_not0

    const-string v0, "MIUI 12.0.3 (TutuM1203)"

    return-object v0

    :cond_cs_not0
    const-string v1, "1"

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :cond_cs_not1

    const-string v0, "MIUI 12.0.7/8 (TutuM1207)"

    return-object v0

    :cond_cs_not1
    const-string v1, "2"

    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :cond_cs_done

    const-string v0, "Stock (Tutu = H104)"

    return-object v0

    :cond_cs_done
    const-string v0, "persist.vendor.audio.calfile0"

    invoke-static {v0}, Lcom/miui/misound/patch/PropShim;->get(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    if-eqz v0, :cond_def

    const-string v1, "TutuM1203"

    invoke-virtual {v0, v1}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v1

    if-eqz v1, :cond_not0

    const-string v0, "MIUI 12.0.3 (TutuM1203)"

    return-object v0

    :cond_not0
    const-string v1, "TutuM1207"

    invoke-virtual {v0, v1}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v1

    if-eqz v1, :cond_not1

    const-string v0, "MIUI 12.0.7/8 (TutuM1207)"

    return-object v0

    :cond_not1
    const-string v1, "/Tutu/"

    invoke-virtual {v0, v1}, Ljava/lang/String;->contains(Ljava/lang/CharSequence;)Z

    move-result v1

    if-eqz v1, :cond_def

    const-string v0, "Stock (Tutu = H104)"

    return-object v0

    :cond_def
    const-string v0, "Stock (default)"

    return-object v0
.end method

.method public static show(Landroid/content/Context;)V
    .locals 5

    const-string v0, "TuningPatch"

    const-string v1, "show() entered"

    invoke-static {v0, v1}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I

    :try_start_0
    new-instance v0, Landroid/app/AlertDialog$Builder;

    invoke-direct {v0, p0}, Landroid/app/AlertDialog$Builder;-><init>(Landroid/content/Context;)V

    const-string v1, "Speaker tuning (ACDB)"

    invoke-virtual {v0, v1}, Landroid/app/AlertDialog$Builder;->setTitle(Ljava/lang/CharSequence;)Landroid/app/AlertDialog$Builder;

    move-result-object v0

    const/4 v1, 0x3

    new-array v1, v1, [Ljava/lang/CharSequence;

    const/4 v2, 0x0

    const-string v3, "MIUI 12.0.3 (TutuM1203)"

    aput-object v3, v1, v2

    const/4 v2, 0x1

    const-string v3, "MIUI 12.0.7/8 (TutuM1207)"

    aput-object v3, v1, v2

    const/4 v2, 0x2

    const-string v3, "Stock tuning (Tutu = H104)"

    aput-object v3, v1, v2

    invoke-static {}, Lcom/miui/misound/patch/Tuning;->currentIndex()I

    move-result v2

    new-instance v3, Lcom/miui/misound/patch/Tuning$Pick;

    invoke-direct {v3, p0}, Lcom/miui/misound/patch/Tuning$Pick;-><init>(Landroid/content/Context;)V

    invoke-virtual {v0, v1, v2, v3}, Landroid/app/AlertDialog$Builder;->setSingleChoiceItems([Ljava/lang/CharSequence;ILandroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;

    move-result-object v0

    invoke-virtual {v0}, Landroid/app/AlertDialog$Builder;->show()Landroid/app/AlertDialog;

    const-string v1, "TuningPatch"

    const-string v2, "show(): Builder.show() returned"

    invoke-static {v1, v2}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I

    :try_end_0
    .catch Ljava/lang/Throwable; {:try_start_0 .. :try_end_0} :catch_0

    return-void

    :catch_0
    move-exception v0

    return-void
.end method
