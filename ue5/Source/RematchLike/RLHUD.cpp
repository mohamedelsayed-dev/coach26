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
	static UTexture2D* PlateOrange = LoadObject<UTexture2D>(nullptr, TEXT("/Game/UI/plate_orange.plate_orange"));
	static UTexture2D* PlateBlue = LoadObject<UTexture2D>(nullptr, TEXT("/Game/UI/plate_blue.plate_blue"));
	static UTexture2D* PlateCream = LoadObject<UTexture2D>(nullptr, TEXT("/Game/UI/plate_cream.plate_cream"));
	static UTexture2D* IcoShoot = LoadObject<UTexture2D>(nullptr, TEXT("/Game/UI/icon_shoot_fill78.icon_shoot_fill78"));
	static UTexture2D* IcoPass = LoadObject<UTexture2D>(nullptr, TEXT("/Game/UI/icon_pass_fill78.icon_pass_fill78"));
	static UTexture2D* IcoSprint = LoadObject<UTexture2D>(nullptr, TEXT("/Game/UI/icon_sprint_fill78.icon_sprint_fill78"));
	static UTexture2D* IcoTackle = LoadObject<UTexture2D>(nullptr, TEXT("/Game/UI/icon_tackle_fill78.icon_tackle_fill78"));
	static UTexture2D* ScoreBar = LoadObject<UTexture2D>(nullptr, TEXT("/Game/UI/scoreboard_plain.scoreboard_plain"));
	static UTexture2D* RadarArt = LoadObject<UTexture2D>(nullptr, TEXT("/Game/UI/radar_nodots.radar_nodots"));
	// textures stream in async on the first frames; never hand Canvas a null resource
	auto SafeDraw = [&](UTexture2D* T, float X, float Y, float W, float H, const FLinearColor& Tint)
	{
		if (T && T->GetResource()) { DrawTexture(T, X, Y, W, H, 0.f, 0.f, 1.f, 1.f, Tint); }
	};

	const FLinearColor Panel(0.03f, 0.04f, 0.07f, 0.72f);
	const FLinearColor Warm(1.f, 0.72f, 0.30f, 1.f);
	const FLinearColor Cool(0.42f, 0.86f, 0.95f, 1.f);

	// scoreboard: supplied bar art, real score drawn on top
	const float BX = 33.f * SX, BY = 22.f * SY;
	const float BW = 272.f * SX, BH = BW * (213.f / 1128.f);
	SafeDraw(ScoreBar, BX, BY, BW, BH, FLinearColor::White);
	DrawRect(Warm, BX + BW * 0.052f, BY + BH * 0.74f, BW * 0.118f, BH * 0.038f);
	DrawRect(Cool, BX + BW * 0.617f, BY + BH * 0.74f, BW * 0.118f, BH * 0.038f);
	DrawText(TEXT("CAI"), Warm, BX + BW * 0.052f, BY + BH * 0.20f, Font, 0.80f * SY);
	DrawText(TEXT("ALX"), Cool, BX + BW * 0.617f, BY + BH * 0.20f, Font, 0.80f * SY);
	DrawText(FString::Printf(TEXT("%d  -  %d"), GM->HomeScore, GM->AwayScore),
		FLinearColor(0.97f, 0.97f, 0.95f, 1.f), BX + BW * 0.395f, BY + BH * 0.10f, Font, 1.30f * SY);
	const int32 Secs = FMath::CeilToInt(GM->MatchClock);
	DrawText(FString::Printf(TEXT("%02d:%02d"), Secs / 60, Secs % 60), FLinearColor(1.f, 0.80f, 0.18f, 1.f), BX + BW * 0.845f, BY + BH * 0.24f, Font, 0.66f * SY);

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
	DrawText(PhaseText, PhaseColour, BX, BY + BH + 5.f * SY, Small, 1.f * SY);

	// circular arcade controls: analog stick bottom left, action buttons bottom right
	auto FillCircle = [&](const FVector2D& C, float R, const FLinearColor& Col)
	{
		const int32 Steps = FMath::Clamp((int32)(R * 0.6f), 10, 60);
		const float StepH = (2.f * R) / Steps;
		for (int32 i = 0; i < Steps; ++i)
		{
			const float Y = -R + StepH * (i + 0.5f);
			const float W = FMath::Sqrt(FMath::Max(0.f, R * R - Y * Y));
			DrawRect(Col, C.X - W, C.Y + Y - StepH * 0.5f, W * 2.f, StepH + 1.f);
		}
	};
	auto RingCircle = [&](const FVector2D& C, float R, const FLinearColor& Col, float Th)
	{
		FVector2D Prev = C + FVector2D(R, 0.f);
		for (int32 i = 1; i <= 48; ++i)
		{
			const float A = (2.f * PI * i) / 48.f;
			const FVector2D P = C + FVector2D(FMath::Cos(A) * R, FMath::Sin(A) * R);
			DrawLine(Prev.X, Prev.Y, P.X, P.Y, Col, Th);
			Prev = P;
		}
	};

	const FLinearColor Glass(0.05f, 0.07f, 0.11f, 0.42f);
	const FLinearColor Rim(0.72f, 0.82f, 0.92f, 0.55f);
	const FLinearColor Icon(1.f, 1.f, 1.f, 0.95f);

	// left thumb stick
	const FVector2D StickC(152.f * SX, 566.f * SY);
	const float StickR = 92.f * SX;
	FillCircle(StickC, StickR, FLinearColor(0.03f, 0.05f, 0.09f, 0.55f));
	RingCircle(StickC, StickR, FLinearColor(0.02f, 0.03f, 0.06f, 0.95f), 6.f * SX);
	RingCircle(StickC, StickR - 3.f * SX, FLinearColor(0.85f, 0.90f, 1.f, 0.55f), 1.5f);
	FVector2D StickDir(0.f, 0.f);
	if (GM->UserPlayer)
	{
		FVector V = GM->UserPlayer->GetVelocity();
		V.Z = 0.f;
		if (V.SizeSquared() > 25.f) { StickDir = FVector2D(V.X, V.Y).GetSafeNormal(); }
	}
	const FVector2D KnobC = StickC + StickDir * (StickR * 0.46f);
	FillCircle(KnobC, 38.f * SX, FLinearColor(0.05f, 0.08f, 0.14f, 0.96f));
	RingCircle(KnobC, 38.f * SX, FLinearColor(0.95f, 0.97f, 1.f, 0.95f), 3.f * SX);

	// action buttons: supplied plates with the supplied icons on top, spaced clear of each other
	// four plates on a fixed ring: equal radius, equal 90-degree gaps, whole cluster inside a 24px safe margin
	const float BtnR = 40.f * SX;
	const float RingR = 76.f * SX;
	const FVector2D RingC(1128.f * SX, 512.f * SY);
	const float ShootR = BtnR, PassR = BtnR, SprintR = BtnR, TackleR = BtnR;
	const FVector2D ShootC(RingC.X + RingR, RingC.Y);
	const FVector2D SprintC(RingC.X, RingC.Y + RingR * (SY / SX));
	const FVector2D PassC(RingC.X - RingR, RingC.Y);
	const FVector2D TackleC(RingC.X, RingC.Y - RingR * (SY / SX));
	const bool bSprinting = GM->GetUserStamina() < 0.995f;

	auto DrawButton = [&](const FVector2D& C, float R, UTexture2D* Plate, UTexture2D* Ico, float Alpha, float IcoScale)
	{
		SafeDraw(Plate, C.X - R, C.Y - R, R * 2.f, R * 2.f, FLinearColor(1.f, 1.f, 1.f, Alpha));
		if (Ico)
		{
			const float IS = R * 2.f * IcoScale;
			SafeDraw(Ico, C.X - IS * 0.5f, C.Y - IS * 0.5f, IS, IS, FLinearColor(1.f, 1.f, 1.f, Alpha));
		}
	};
	DrawButton(ShootC, ShootR, PlateOrange, IcoShoot, 1.f, 1.f);
	DrawButton(PassC, PassR, PlateBlue, IcoPass, 1.f, 0.92f);
	DrawButton(SprintC, SprintR, PlateCream, IcoSprint, bSprinting ? 1.f : 0.88f, 1.f);
	DrawButton(TackleC, TackleR, PlateBlue, IcoTackle, 1.f, 0.92f);

	// radar, top right, clear of the thumb cluster: 222 px circle centred near (1136, 577) at 1280x720
	const FVector2D RadarCentre(1181.f * SX, 152.f * SY);
	const float RadarRadius = 59.f * SX;
	// supplied dotless radar art; the real ten positions are drawn on top below
	FillCircle(RadarCentre, RadarRadius, FLinearColor(0.03f, 0.05f, 0.08f, 0.93f));
	SafeDraw(RadarArt, RadarCentre.X - RadarRadius, RadarCentre.Y - RadarRadius,
		RadarRadius * 2.f, RadarRadius * 2.f, FLinearColor::White);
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
