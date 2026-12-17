#include "RLHUD.h"
#include "RLGameMode.h"
#include "RLCharacter.h"
#include "RLBall.h"
#include "Engine/Canvas.h"
#include "Engine/Engine.h"
#include "Engine/Font.h"
#include "Kismet/GameplayStatics.h"

void ARLHUD::DrawHUD()
{
	Super::DrawHUD();
	if (!Canvas) { return; }

	ARLGameMode* GM = Cast<ARLGameMode>(UGameplayStatics::GetGameMode(this));
	if (!GM) { return; }

	const float SX = Canvas->SizeX / 1280.f;
	const float SY = Canvas->SizeY / 720.f;
	UFont* Font = GEngine ? GEngine->GetMediumFont() : nullptr;
	UFont* Small = GEngine ? GEngine->GetSmallFont() : nullptr;

	const FLinearColor Panel(0.03f, 0.04f, 0.07f, 0.72f);
	const FLinearColor Warm(1.f, 0.72f, 0.30f, 1.f);
	const FLinearColor Cool(0.42f, 0.86f, 0.95f, 1.f);

	// scoreboard, top left (spec: x 33..234, y 33..60 at 1280x720)
	DrawRect(Panel, 33.f * SX, 33.f * SY, 201.f * SX, 27.f * SY);
	DrawRect(Warm, 33.f * SX, 33.f * SY, 6.f * SX, 27.f * SY);
	DrawText(FString::Printf(TEXT("%d"), GM->HomeScore), Warm, 52.f * SX, 38.f * SY, Font, 1.05f * SY);
	DrawText(TEXT("-"), FLinearColor(0.85f, 0.87f, 0.9f, 1.f), 78.f * SX, 38.f * SY, Font, 1.05f * SY);
	DrawText(FString::Printf(TEXT("%d"), GM->AwayScore), Cool, 96.f * SX, 38.f * SY, Font, 1.05f * SY);

	const int32 Secs = FMath::CeilToInt(GM->MatchClock);
	DrawText(FString::Printf(TEXT("%02d:%02d"), Secs / 60, Secs % 60), FLinearColor(0.95f, 0.96f, 0.98f, 1.f), 165.f * SX, 38.f * SY, Font, 1.05f * SY);

	// rule / message line under the scoreboard
	FString PhaseText = TEXT("5v5  ARCADE  CUP");
	FLinearColor PhaseColour(0.85f, 0.88f, 0.92f, 0.9f);
	if (GM->Phase == ERLPhase::LastDefense)
	{
		PhaseText = FString::Printf(TEXT("LAST DEFENSE   %02d"), FMath::CeilToInt(GM->LastDefenseClock));
		PhaseColour = FLinearColor(1.f, 0.45f, 0.25f, 1.f);
	}
	else if (GM->Phase == ERLPhase::FullTime)
	{
		PhaseText = TEXT("FULL TIME");
		PhaseColour = FLinearColor(1.f, 0.95f, 0.55f, 1.f);
	}
	DrawText(PhaseText, PhaseColour, 33.f * SX, 66.f * SY, Small, 1.f * SY);

	// stamina bar, bottom centre (spec: x 521..761, y 664..678)
	const float BarX = 521.f * SX, BarY = 664.f * SY, BarW = 240.f * SX, BarH = 14.f * SY;
	DrawRect(Panel, BarX - 4.f * SX, BarY - 4.f * SY, BarW + 8.f * SX, BarH + 8.f * SY);
	DrawRect(FLinearColor(0.10f, 0.11f, 0.14f, 1.f), BarX, BarY, BarW, BarH);
	const float Stam = FMath::Clamp(GM->GetUserStamina(), 0.f, 1.f);
	DrawRect(FMath::Lerp(FLinearColor(0.95f, 0.30f, 0.20f, 1.f), FLinearColor(0.35f, 0.92f, 0.55f, 1.f), Stam), BarX, BarY, BarW * Stam, BarH);
	DrawText(TEXT("SPRINT"), FLinearColor(0.9f, 0.92f, 0.95f, 0.95f), BarX, BarY - 20.f * SY, Small, 1.f * SY);

	// ability wheel, bottom left
	for (int32 i = 0; i < 4; ++i)
	{
		const float AX = (60.f + (i % 2) * 52.f) * SX;
		const float AY = (620.f + (i / 2) * 52.f) * SY;
		DrawRect(Panel, AX, AY, 44.f * SX, 44.f * SY);
		DrawText(FString::Printf(TEXT("%d"), i + 1), FLinearColor(0.85f, 0.88f, 0.92f, 1.f), AX + 16.f * SX, AY + 12.f * SY, Small, 1.f * SY);
	}

	// radar, bottom right: 222 px circle centred near (1136, 577) at 1280x720
	const FVector2D RadarCentre(1136.f * SX, 577.f * SY);
	const float RadarRadius = 98.f * SX;
	// no filled panel: the reference radar is a faint glass ring, not a grey box
	DrawRect(FLinearColor(0.04f, 0.06f, 0.09f, 0.16f), RadarCentre.X - RadarRadius, RadarCentre.Y - RadarRadius, RadarRadius * 2.f, RadarRadius * 2.f);
	{
		FVector2D Prev = RadarCentre + FVector2D(RadarRadius, 0.f);
		for (int32 i = 1; i <= 32; ++i)
		{
			const float Ang = (2.f * PI * i) / 32.f;
			const FVector2D P = RadarCentre + FVector2D(FMath::Cos(Ang) * RadarRadius, FMath::Sin(Ang) * RadarRadius);
			DrawLine(Prev.X, Prev.Y, P.X, P.Y, FLinearColor(0.62f, 0.80f, 0.88f, 0.30f), 1.f);
			Prev = P;
		}
	}
	for (ARLCharacter* P : GM->Players)
	{
		if (!P) { continue; }
		const FVector L = P->GetActorLocation();
		const FVector2D Dot = RadarCentre + FVector2D(L.X / 2400.f, L.Y / 2400.f) * RadarRadius;
		DrawRect(P->Team == 0 ? Warm : Cool, Dot.X - 1.6f * SX, Dot.Y - 1.6f * SY, 3.2f * SX, 3.2f * SY);
	}
	if (GM->Ball)
	{
		const FVector L = GM->Ball->GetActorLocation();
		const FVector2D Dot = RadarCentre + FVector2D(L.X / 2400.f, L.Y / 2400.f) * RadarRadius;
		DrawRect(FLinearColor::White, Dot.X - 2.5f * SX, Dot.Y - 2.5f * SY, 5.f * SX, 5.f * SY);
	}

	// name tags and number badges over the players
	APlayerController* PC = GetOwningPlayerController();
	if (PC)
	{
		for (ARLCharacter* P : GM->Players)
		{
			if (!P) { continue; }
			FVector2D Screen;
			const FVector Head = P->GetActorLocation() + FVector(0.f, 0.f, 120.f);
			if (UGameplayStatics::ProjectWorldToScreen(PC, Head, Screen, true))
			{
				const FString Tag = FString::Printf(TEXT("%d"), P->ShirtNumber);
				DrawText(Tag, P->Team == 0 ? Warm : Cool, Screen.X - 5.f * SX, Screen.Y - 10.f * SY, Small, 1.f * SY);
			}
		}
	}

	if (GM->ToastClock > 0.f && !GM->ToastText.IsEmpty())
	{
		const float A = FMath::Clamp(GM->ToastClock, 0.f, 1.f);
		const float TW = 360.f * SX, TH = 38.f * SY;
		DrawRect(FLinearColor(0.03f, 0.04f, 0.07f, 0.72f * A), 640.f * SX - TW * 0.5f, 96.f * SY, TW, TH);
		DrawText(GM->ToastText, FLinearColor(1.f, 1.f, 1.f, A), 640.f * SX - TW * 0.34f, 104.f * SY, Font, 1.15f * SY);
	}

	// goal banner
	if (GM->GoalFlash > 0.f)
	{
		const float Alpha = FMath::Clamp(GM->GoalFlash, 0.f, 1.f);
		DrawRect(FLinearColor(0.95f, 0.55f, 0.15f, 0.85f * Alpha), 440.f * SX, 120.f * SY, 400.f * SX, 44.f * SY);
		DrawText(TEXT("GOAL  -  REPLAY"), FLinearColor(0.05f, 0.05f, 0.08f, Alpha), 470.f * SX, 130.f * SY, Font, 1.2f * SY);
	}
}
