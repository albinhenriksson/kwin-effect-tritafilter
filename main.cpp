/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "tritafilter.h"

namespace KWin
{

KWIN_EFFECT_FACTORY_SUPPORTED(TritaFilterEffect, "metadata.json", return TritaFilterEffect::supported();)

} // namespace KWin

#include "main.moc"
