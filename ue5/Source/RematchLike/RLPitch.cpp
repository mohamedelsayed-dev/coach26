#include "RLPitch.h"
#include "Components/StaticMeshComponent.h"
#include "Components/SceneComponent.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Engine/DirectionalLight.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/SkyAtmosphereComponent.h"
#include "Engine/PostProcessVolume.h"
#include "Engine/SkyLight.h"
#include "Components/SkyLightComponent.h"
#include "Engine/ExponentialHeightFog.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "Engine/World.h"
#include "UObject/ConstructorHelpers.h"

ARLPitch::ARLPitch()
{
	PrimaryActorTick.bCanEverTick = false;
	Root = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
	RootComponent = Root;
	static ConstructorHelpers::FObjectFinder<UStaticMesh> CubeFinder(TEXT("/Engine/BasicShapes/Cube.Cube"));
	static ConstructorHelpers::FObjectFinder<UStaticMesh> CylFinder(TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
	if (CubeFinder.Succeeded()) { CubeMesh = CubeFinder.Object; }
	if (CylFinder.Succeeded()) { CylMesh = CylFinder.Object; }
	BaseMat = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
}

UMaterialInterface* ARLPitch::MatFor(const FLinearColor& Colour)
{
	if (!BaseMat) { return nullptr; }
	UMaterialInstanceDynamic* Mid = UMaterialInstanceDynamic::Create(BaseMat, this);
	Mid->SetVectorParameterValue(TEXT("Color"), Colour);
	ColourMats.Add(Mid);
	return Mid;
}

UStaticMeshComponent* ARLPitch::AddBox(const FVector& Centre, const FVector& Size, const FLinearColor& Colour, bool bCollide, bool bVisible)
{
	if (!CubeMesh) { return nullptr; }
	UStaticMeshComponent* Comp = NewObject<UStaticMeshComponent>(this);
	Comp->SetStaticMesh(CubeMesh);
	Comp->SetupAttachment(Root);
	Comp->RegisterComponent();
	Comp->SetWorldLocation(Centre);
	Comp->SetWorldScale3D(Size / 100.f);
	Comp->SetMobility(EComponentMobility::Static);
	if (UMaterialInterface* M = MatFor(Colour)) { Comp->SetMaterial(0, M); }
	Comp->SetCollisionEnabled(bCollide ? ECollisionEnabled::QueryAndPhysics : ECollisionEnabled::NoCollision);
	Comp->SetCollisionProfileName(bCollide ? TEXT("BlockAll") : TEXT("NoCollision"));
	Comp->SetVisibility(bVisible);
	Comp->SetCastShadow(bVisible);
	return Comp;
}

UStaticMeshComponent* ARLPitch::AddCyl(const FVector& Centre, float Radius, float Height, const FLinearColor& Colour)
{
	if (!CylMesh) { return nullptr; }
	UStaticMeshComponent* Comp = NewObject<UStaticMeshComponent>(this);
	Comp->SetStaticMesh(CylMesh);
	Comp->SetupAttachment(Root);
	Comp->RegisterComponent();
	Comp->SetWorldLocation(Centre);
	Comp->SetWorldScale3D(FVector(Radius / 50.f, Radius / 50.f, Height / 100.f));
	if (UMaterialInterface* M = MatFor(Colour)) { Comp->SetMaterial(0, M); }
	Comp->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	return Comp;
}

void ARLPitch::AddLine(const FVector& A, const FVector& B, float Thickness, const FLinearColor& Colour)
{
	const FVector Delta = B - A;
	const float Length = Delta.Size2D();
	if (Length < 1.f) { return; }
	const FRotator Rot(0.f, Delta.Rotation().Yaw, 0.f);
	const FVector Centre = (A + B) * 0.5f + FVector(0.f, 0.f, 1.5f);
	if (!CubeMesh) { return; }
	UStaticMeshComponent* Comp = NewObject<UStaticMeshComponent>(this);
	Comp->SetStaticMesh(CubeMesh);
	Comp->SetupAttachment(Root);
	Comp->RegisterComponent();
	Comp->SetWorldLocation(Centre);
	Comp->SetWorldRotation(Rot);
	Comp->SetWorldScale3D(FVector(Length / 100.f, Thickness / 100.f, 3.f / 100.f));
	if (UMaterialInterface* M = MatFor(Colour)) { Comp->SetMaterial(0, M); }
	Comp->SetCollisionEnabled(ECollisionEnabled::NoCollision);
}

void ARLPitch::AddCircle(const FVector& Centre, float Radius, int32 Segments, float Thickness, const FLinearColor& Colour)
{
	FVector Prev = Centre + FVector(Radius, 0.f, 0.f);
	for (int32 i = 1; i <= Segments; ++i)
	{
		const float Ang = (2.f * PI * i) / Segments;
		const FVector P = Centre + FVector(FMath::Cos(Ang) * Radius, FMath::Sin(Ang) * Radius, 0.f);
		AddLine(Prev, P, Thickness, Colour);
		Prev = P;
	}
}

void ARLPitch::AddGoal(float X, float Dir)
{
	const FLinearColor Post(0.96f, 0.96f, 0.96f);
	const float R = 7.f;
	AddCyl(FVector(X, -GoalHalfWidth, GoalHeight * 0.5f), R, GoalHeight, Post);
	AddCyl(FVector(X, GoalHalfWidth, GoalHeight * 0.5f), R, GoalHeight, Post);
	AddBox(FVector(X, 0.f, GoalHeight), FVector(R * 2.f, GoalHalfWidth * 2.f + R * 2.f, R * 2.f), Post, false, true);
	// net built from thin bars so it reads as netting instead of a solid wall
	const FLinearColor Net(0.88f, 0.90f, 0.93f);
	const float NetDepth = 170.f;
	const float NetX = X + Dir * NetDepth;
	const float StepY = GoalHalfWidth / 6.f;
	const float StepZ = GoalHeight / 6.f;
	for (float Y = -GoalHalfWidth; Y <= GoalHalfWidth + 1.f; Y += StepY)
	{
		AddBox(FVector(NetX, Y, GoalHeight * 0.5f), FVector(2.5f, 2.5f, GoalHeight), Net, false, true);
	}
	for (float Z = StepZ; Z < GoalHeight; Z += StepZ)
	{
		AddBox(FVector(NetX, 0.f, Z), FVector(2.5f, GoalHalfWidth * 2.f, 2.5f), Net, false, true);
	}
	for (int32 Side = 0; Side < 2; ++Side)
	{
		const float Y = (Side == 0) ? -GoalHalfWidth : GoalHalfWidth;
		for (float D = 0.f; D <= NetDepth; D += NetDepth / 5.f)
		{
			AddBox(FVector(X + Dir * D, Y, GoalHeight * 0.5f), FVector(2.5f, 2.5f, GoalHeight), Net, false, true);
		}
		for (float Z = StepZ; Z < GoalHeight; Z += StepZ)
		{
			AddBox(FVector(X + Dir * NetDepth * 0.5f, Y, Z), FVector(NetDepth, 2.5f, 2.5f), Net, false, true);
		}
	}
}

void ARLPitch::AddStands()
{
	const FLinearColor Stand(0.22f, 0.16f, 0.42f);
	const FLinearColor Stand2(0.10f, 0.30f, 0.36f);
	AddBox(FVector(0.f, HalfWidth + 520.f, 240.f), FVector(HalfLength * 2.f + 1400.f, 700.f, 480.f), Stand, false, true);
	AddBox(FVector(0.f, -HalfWidth - 520.f, 240.f), FVector(HalfLength * 2.f + 1400.f, 700.f, 480.f), Stand2, false, true);
	AddBox(FVector(HalfLength + 620.f, 0.f, 240.f), FVector(700.f, HalfWidth * 2.f, 480.f), Stand2, false, true);
	AddBox(FVector(-HalfLength - 620.f, 0.f, 240.f), FVector(700.f, HalfWidth * 2.f, 480.f), Stand, false, true);

	// block-colour crowd
	const FLinearColor CrowdColours[4] = {
		FLinearColor(0.95f, 0.62f, 0.18f), FLinearColor(0.90f, 0.28f, 0.42f),
		FLinearColor(0.28f, 0.78f, 0.66f), FLinearColor(0.55f, 0.45f, 0.90f) };
	for (int32 i = 0; i < 90; ++i)
	{
		const float T = (float)i / 89.f;
		const float X = FMath::Lerp(-HalfLength - 300.f, HalfLength + 300.f, T);
		const float SideY = (i % 2 == 0) ? (HalfWidth + 190.f) : -(HalfWidth + 190.f);
		const float Dir = (SideY > 0.f) ? 1.f : -1.f;
		for (int32 Tier = 0; Tier < 3; ++Tier)
		{
			const float Z = 190.f + Tier * 115.f + (float)((i * 37) % 55);
			const float Y = SideY + Dir * (float)Tier * 105.f;
			AddBox(FVector(X, Y, Z), FVector(84.f, 84.f, 108.f), CrowdColours[(i + Tier) % 4], false, true);
		}
	}
	// dense crowd painted on both end-stand faces
	for (int32 End = 0; End < 2; ++End)
	{
		const float Dir = (End == 0) ? 1.f : -1.f;
		const float FaceX = Dir * (HalfLength + 268.f);
		for (int32 Row = 0; Row < 6; ++Row)
		{
			const float Z = 150.f + Row * 58.f;
			for (int32 Col = 0; Col < 30; ++Col)
			{
				const int32 H = Row * 131 + Col * 977 + End * 31;
				const float JY = (float)((H % 41) - 20) * 1.6f;
				const float JZ = (float)((H / 7 % 23) - 11) * 0.9f;
				const float Y = -HalfWidth - 210.f + Col * 145.f + JY;
				const int32 Pick = (H / 13) % 4;
				const float Shade = 0.62f + 0.38f * (float)((H / 3) % 5) / 4.f;
				const FLinearColor C = CrowdColours[Pick] * Shade;
				const float W = 78.f + (float)((H / 11) % 22);
				AddBox(FVector(FaceX, Y, Z + JZ), FVector(14.f, W, 44.f + (float)((H / 17) % 10)), C, false, true);
			}
		}
	}
	AddBox(FVector(HalfLength + 268.f, 0.f, 505.f), FVector(20.f, HalfWidth * 2.f + 700.f, 26.f), FLinearColor(0.06f, 0.08f, 0.11f), false, true);
	AddBox(FVector(-HalfLength - 268.f, 0.f, 505.f), FVector(20.f, HalfWidth * 2.f + 700.f, 26.f), FLinearColor(0.06f, 0.08f, 0.11f), false, true);
	for (int32 Corner = 0; Corner < 4; ++Corner)
	{
		const float CX = ((Corner & 1) ? 1.f : -1.f) * (HalfLength + 420.f);
		const float CY = ((Corner & 2) ? 1.f : -1.f) * (HalfWidth + 420.f);
		AddCyl(FVector(CX, CY, 330.f), 26.f, 660.f, FLinearColor(0.16f, 0.17f, 0.20f));
		AddBox(FVector(CX, CY, 690.f), FVector(190.f, 70.f, 26.f), FLinearColor(0.10f, 0.11f, 0.13f), false, true);
		AddBox(FVector(CX, CY, 706.f), FVector(170.f, 56.f, 8.f), FLinearColor(0.95f, 0.96f, 0.92f), false, true);
	}
	AddAdBoards();
}

void ARLPitch::AddAdBoards()
{
	const FLinearColor Brands[5] = {
		FLinearColor(0.92f, 0.12f, 0.42f), FLinearColor(0.04f, 0.70f, 0.86f),
		FLinearColor(0.97f, 0.72f, 0.08f), FLinearColor(0.52f, 0.16f, 0.94f), FLinearColor(0.10f, 0.82f, 0.42f) };
	const float BoardH = 78.f;
	const float BoardZ = 39.f;
	const float BoardY = HalfWidth + 128.f;
	const float SegLen = 620.f;
	int32 Idx = 0;
	for (float X = -HalfLength - 150.f; X < HalfLength + 150.f; X += SegLen)
	{
		for (int32 Side = 0; Side < 2; ++Side)
		{
			const float Y = (Side == 0) ? BoardY : -BoardY;
			AddBox(FVector(X + SegLen * 0.5f, Y, BoardZ), FVector(SegLen - 26.f, 18.f, BoardH), Brands[Idx % 5], false, true);
			++Idx;
		}
	}
	for (int32 Side = 0; Side < 2; ++Side)
	{
		const float X = (Side == 0) ? (HalfLength + 290.f) : -(HalfLength + 290.f);
		for (float Y = -HalfWidth + 100.f; Y < HalfWidth - 100.f; Y += SegLen)
		{
			AddBox(FVector(X, Y + SegLen * 0.5f, BoardZ), FVector(18.f, SegLen - 26.f, BoardH), Brands[Idx % 5], false, true);
			++Idx;
		}
	}
}

void ARLPitch::AddLighting()
{
	UWorld* World = GetWorld();
	if (!World) { return; }
	FActorSpawnParameters Params;
	Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;

	ADirectionalLight* Sun = World->SpawnActor<ADirectionalLight>(FVector(0.f, 0.f, 3000.f), FRotator(-31.f, 35.f, 0.f), Params);
	if (Sun)
	{
		if (UDirectionalLightComponent* LightComp = Cast<UDirectionalLightComponent>(Sun->GetLightComponent()))
		{
			LightComp->SetMobility(EComponentMobility::Movable);
			LightComp->SetIntensity(2.6f);
			LightComp->SetCastShadows(true);
			LightComp->LightSourceAngle = 1.2f;
			LightComp->SetLightColor(FLinearColor(1.f, 0.93f, 0.79f));
			LightComp->SetForwardShadingPriority(1);
		}
	}

	ADirectionalLight* Fill = World->SpawnActor<ADirectionalLight>(FVector(0.f, 0.f, 2500.f), FRotator(-22.f, 175.f, 0.f), Params);
	if (Fill)
	{
		if (UDirectionalLightComponent* FillComp = Cast<UDirectionalLightComponent>(Fill->GetLightComponent()))
		{
			FillComp->SetMobility(EComponentMobility::Movable);
			FillComp->SetIntensity(3.2f);
			FillComp->SetLightColor(FLinearColor(0.55f, 0.68f, 1.f));
			FillComp->SetCastShadows(false);
			FillComp->SetForwardShadingPriority(0);
		}
	}

	ADirectionalLight* Rim = World->SpawnActor<ADirectionalLight>(FVector(0.f, 0.f, 2500.f), FRotator(-12.f, 95.f, 0.f), Params);
	if (Rim)
	{
		if (UDirectionalLightComponent* RimComp = Cast<UDirectionalLightComponent>(Rim->GetLightComponent()))
		{
			RimComp->SetMobility(EComponentMobility::Movable);
			RimComp->SetIntensity(1.8f);
			RimComp->SetLightColor(FLinearColor(1.f, 0.85f, 0.7f));
			RimComp->SetCastShadows(false);
			RimComp->SetForwardShadingPriority(0);
		}
	}

	ADirectionalLight* Rim2 = World->SpawnActor<ADirectionalLight>(FVector(0.f, 0.f, 2500.f), FRotator(-16.f, -60.f, 0.f), Params);
	if (Rim2)
	{
		if (UDirectionalLightComponent* Rim2Comp = Cast<UDirectionalLightComponent>(Rim2->GetLightComponent()))
		{
			Rim2Comp->SetMobility(EComponentMobility::Movable);
			Rim2Comp->SetIntensity(1.8f);
			Rim2Comp->SetLightColor(FLinearColor(0.8f, 0.9f, 1.f));
			Rim2Comp->SetCastShadows(false);
			Rim2Comp->SetForwardShadingPriority(0);
		}
	}

	World->SpawnActor<ASkyAtmosphere>(FVector::ZeroVector, FRotator::ZeroRotator, Params);

	// thin atmospheric haze so the far stand sits back instead of reading as a flat wall
	AExponentialHeightFog* Fog = World->SpawnActor<AExponentialHeightFog>(FVector(0.f, 0.f, 120.f), FRotator::ZeroRotator, Params);
	if (Fog)
	{
		if (UExponentialHeightFogComponent* FogComp = Fog->GetComponent())
		{
			FogComp->SetFogDensity(0.0055f);
			FogComp->SetFogHeightFalloff(0.12f);
			FogComp->SetFogInscatteringColor(FLinearColor(0.42f, 0.52f, 0.72f));
			FogComp->SetStartDistance(4200.f);
		}
	}

	ASkyLight* Sky = World->SpawnActor<ASkyLight>(FVector(0.f, 0.f, 600.f), FRotator::ZeroRotator, Params);
	if (Sky)
	{
		if (USkyLightComponent* SkyComp = Sky->GetLightComponent())
		{
			SkyComp->SetMobility(EComponentMobility::Movable);
			SkyComp->SourceType = ESkyLightSourceType::SLS_CapturedScene;
			SkyComp->bRealTimeCapture = true;
			SkyComp->SetIntensity(1.6f);
		}
	}

	APostProcessVolume* PP = World->SpawnActor<APostProcessVolume>(FVector::ZeroVector, FRotator::ZeroRotator, Params);
	if (PP)
	{
		PP->bUnbound = true;
		PP->BlendWeight = 1.f;
		PP->Settings.bOverride_AutoExposureMethod = true;
		PP->Settings.AutoExposureMethod = AEM_Histogram;
		PP->Settings.bOverride_AutoExposureBias = true;
		PP->Settings.AutoExposureBias = -0.4f;
		PP->Settings.bOverride_AutoExposureMinBrightness = true;
		PP->Settings.AutoExposureMinBrightness = 0.85f;
		PP->Settings.bOverride_AutoExposureMaxBrightness = true;
		PP->Settings.AutoExposureMaxBrightness = 2.0f;
		PP->Settings.bOverride_ColorSaturation = true;
		PP->Settings.ColorSaturation = FVector4(1.15f, 1.15f, 1.15f, 1.f);
		PP->Settings.bOverride_ColorContrast = true;
		PP->Settings.ColorContrast = FVector4(1.08f, 1.08f, 1.08f, 1.f);
		PP->Settings.bOverride_BloomIntensity = true;
		PP->Settings.BloomIntensity = 0.55f;
		PP->Settings.bOverride_VignetteIntensity = true;
		PP->Settings.VignetteIntensity = 0.42f;
		PP->Settings.bOverride_FilmGrainIntensity = true;
		PP->Settings.FilmGrainIntensity = 0.06f;
		PP->Settings.bOverride_ColorGamma = true;
		PP->Settings.ColorGamma = FVector4(1.02f, 1.0f, 0.97f, 1.f);
	}
}

void ARLPitch::BeginPlay()
{
	Super::BeginPlay();

	const FLinearColor GrassDark(0.010f, 0.082f, 0.038f);
	const FLinearColor GrassLight(0.018f, 0.122f, 0.052f);
	const FLinearColor LineCol(0.92f, 0.95f, 0.92f);

	// ground slab (collides)
	AddBox(FVector(0.f, 0.f, -12.f), FVector(HalfLength * 2.f + 900.f, HalfWidth * 2.f + 900.f, 24.f), GrassDark, true, true);

	// mown stripes
	const int32 StripeCount = 12;
	const float StripeWidth = (HalfLength * 2.f) / StripeCount;
	const FLinearColor GrassMid(0.013f, 0.099f, 0.043f);

	// textured grass when the material exists, flat colour otherwise
	UMaterialInterface* GrassBase = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Materials/M_Grass.M_Grass"));
	UMaterialInstanceDynamic* GrassA = nullptr;
	UMaterialInstanceDynamic* GrassB = nullptr;
	if (GrassBase)
	{
		GrassA = UMaterialInstanceDynamic::Create(GrassBase, this);
		GrassB = UMaterialInstanceDynamic::Create(GrassBase, this);
		GrassA->SetVectorParameterValue(TEXT("Tint"), FLinearColor(0.17f, 0.27f, 0.15f));
		GrassB->SetVectorParameterValue(TEXT("Tint"), FLinearColor(0.12f, 0.20f, 0.11f));
		ColourMats.Add(GrassA);
		ColourMats.Add(GrassB);
	}
	for (int32 i = 0; i < StripeCount; ++i)
	{
		const float X = -HalfLength + StripeWidth * (i + 0.5f);
		UStaticMeshComponent* Stripe = AddBox(FVector(X, 0.f, 0.5f), FVector(StripeWidth, HalfWidth * 2.f, 1.f), (i % 2 == 0) ? GrassLight : GrassMid, false, true);
		if (Stripe && GrassBase)
		{
			Stripe->SetMaterial(0, (i % 2 == 0) ? GrassA : GrassB);
		}
	}

	// apron just outside the touchlines, darker so the pitch reads as a pitch
	const FLinearColor Apron = GrassDark * 0.7f;
	AddBox(FVector(0.f, HalfWidth + 160.f, 0.3f), FVector(HalfLength * 2.f + 640.f, 320.f, 0.6f), Apron, false, true);
	AddBox(FVector(0.f, -HalfWidth - 160.f, 0.3f), FVector(HalfLength * 2.f + 640.f, 320.f, 0.6f), Apron, false, true);
	AddBox(FVector(HalfLength + 160.f, 0.f, 0.3f), FVector(320.f, HalfWidth * 2.f, 0.6f), Apron, false, true);
	AddBox(FVector(-HalfLength - 160.f, 0.f, 0.3f), FVector(320.f, HalfWidth * 2.f, 0.6f), Apron, false, true);

	// touchlines and goal lines
	AddLine(FVector(-HalfLength, -HalfWidth, 0.f), FVector(HalfLength, -HalfWidth, 0.f), 8.f, LineCol);
	AddLine(FVector(-HalfLength, HalfWidth, 0.f), FVector(HalfLength, HalfWidth, 0.f), 8.f, LineCol);
	AddLine(FVector(-HalfLength, -HalfWidth, 0.f), FVector(-HalfLength, HalfWidth, 0.f), 8.f, LineCol);
	AddLine(FVector(HalfLength, -HalfWidth, 0.f), FVector(HalfLength, HalfWidth, 0.f), 8.f, LineCol);
	AddLine(FVector(0.f, -HalfWidth, 0.f), FVector(0.f, HalfWidth, 0.f), 8.f, LineCol);
	AddCircle(FVector::ZeroVector, 480.f, 40, 8.f, LineCol);
	AddBox(FVector(0.f, 0.f, 1.f), FVector(10.f, 10.f, 2.f), LineCol, false, true);

	// penalty areas
	for (int32 Side = 0; Side < 2; ++Side)
	{
		const float S = (Side == 0) ? -1.f : 1.f;
		const float BoxX = S * (HalfLength - 620.f);
		AddLine(FVector(BoxX, -900.f, 0.f), FVector(BoxX, 900.f, 0.f), 8.f, LineCol);
		AddLine(FVector(S * HalfLength, -900.f, 0.f), FVector(BoxX, -900.f, 0.f), 8.f, LineCol);
		AddLine(FVector(S * HalfLength, 900.f, 0.f), FVector(BoxX, 900.f, 0.f), 8.f, LineCol);
	}

	AddGoal(-HalfLength, -1.f);
	AddGoal(HalfLength, 1.f);
	AddStands();
	AddLighting();

	// invisible boundary walls with a gap at each goal mouth
	AddBox(FVector(0.f, HalfWidth + 60.f, 120.f), FVector(HalfLength * 2.f + 400.f, 60.f, 240.f), GrassDark, true, false);
	AddBox(FVector(0.f, -HalfWidth - 60.f, 120.f), FVector(HalfLength * 2.f + 400.f, 60.f, 240.f), GrassDark, true, false);
	const float BackWallY = (HalfWidth - GoalHalfWidth) * 0.5f + GoalHalfWidth;
	for (int32 Side = 0; Side < 2; ++Side)
	{
		const float S = (Side == 0) ? -1.f : 1.f;
		const float SegW = (HalfWidth - GoalHalfWidth);
		AddBox(FVector(S * (HalfLength + 200.f), GoalHalfWidth + SegW * 0.5f, 120.f), FVector(60.f, SegW, 240.f), GrassDark, true, false);
		AddBox(FVector(S * (HalfLength + 200.f), -GoalHalfWidth - SegW * 0.5f, 120.f), FVector(60.f, SegW, 240.f), GrassDark, true, false);
		AddBox(FVector(S * (HalfLength + 260.f), 0.f, 120.f), FVector(60.f, GoalHalfWidth * 2.f, 240.f), GrassDark, true, false);
	}
}
