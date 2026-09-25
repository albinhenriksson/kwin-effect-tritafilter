/*
    kwin-effect-tritafilter — helskärms-färgfilter med hot-reload av GLSL från disk.
    Baserad på KWins inbyggda colorblindnesscorrection-effekt (Fushan Wen, 2023).

    SPDX-License-Identifier: GPL-2.0-or-later
*/

#pragma once

#include "effect/offscreeneffect.h"
#include "opengl/glshader.h"
#include "opengl/glshadermanager.h"

#include <QFileSystemWatcher>
#include <QTimer>

#include <memory>
#include <unordered_set>

namespace KWin
{

class TritaFilterEffect : public OffscreenEffect
{
    Q_OBJECT

public:
    TritaFilterEffect();
    ~TritaFilterEffect() override;

    bool isActive() const override;
    void reconfigure(ReconfigureFlags flags) override;
    int requestedEffectChainPosition() const override;

    static bool supported();

private Q_SLOTS:
    void addWindow(KWin::EffectWindow *w);
    void removeWindow(KWin::EffectWindow *w);
    void scheduleReload();

private:
    bool loadShader();
    void watchShaderFile();

    QString m_shaderPath;
    std::unique_ptr<GLShader> m_shader;
    std::unordered_set<EffectWindow *> m_windows;
    QFileSystemWatcher m_watcher;
    QTimer m_reloadTimer;
};

} // namespace KWin
