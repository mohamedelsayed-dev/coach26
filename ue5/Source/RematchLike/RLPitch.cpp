#include "RLPitch.h"
#include "CrowdSpawner.h"
#include "Components/SkeletalMeshComponent.h"
#include "Animation/AnimSequence.h"
#include "Materials/MaterialInstanceDynamic.h"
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
#include "Components/InstancedStaticMeshComponent.h"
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

UInstancedStaticMeshComponent* ARLPitch::MakeCrowdGroup(const FLinearColor& Colour)
{
	if (!CubeMesh) { return nullptr; }
	UInstancedStaticMeshComponent* Comp = NewObject<UInstancedStaticMeshComponent>(this);
	Comp->SetStaticMesh(CubeMesh);
	Comp->SetupAttachment(Root);
	Comp->RegisterComponent();
	Comp->SetWorldLocation(FVector::ZeroVector);
	Comp->SetMobility(EComponentMobility::Movable);
	if (UMaterialInterface* M = MatFor(Colour)) { Comp->SetMaterial(0, M); }
	Comp->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Comp->SetCastShadow(false);
	CrowdGroups.Add(Comp);
	return Comp;
}

void ARLPitch::AddCrowdInstance(float X, float Y, float Z, int32 Hash)
{
	if (CrowdGroups.Num() == 0) { return; }
	// mostly dark clothing with occasional colour pops, like a real stand
	static const int32 Weighted[20] = { 0, 1, 2, 9, 0, 1, 3, 4, 2, 0, 1, 5, 6, 9, 0, 7, 2, 1, 8, 3 };
	const int32 G = Weighted[(Hash >> 3) % 20] % CrowdGroups.Num();
	const float S = 0.80f + 0.40f * (float)((Hash / 7) % 5) / 4.f;
	const float ZJ = (float)((Hash / 11) % 8);
	const FTransform T(FRotator(0.f, (float)(Hash % 360), 0.f),
		FVector(X, Y, Z + ZJ),
		FVector(0.30f * S, 0.30f * S, 0.36f * S));
	CrowdGroups[G]->AddInstance(T);
	// dark head above the shoulders so each figure reads as a person, not a pixel
	if (CrowdHeadGroup)
	{
		const FTransform Hd(FRotator(0.f, (float)((Hash / 5) % 360), 0.f),
			FVector(X, Y, Z + ZJ + 25.f * S),
			FVector(0.17f * S, 0.17f * S, 0.18f * S));
		CrowdHeadGroup->AddInstance(Hd);
	}
}

void ARLPitch::AddStadiumLighting()
{
	UWorld* World = GetWorld();
	if (!World) { return; }

	FActorSpawnParameters Params;
	Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;

	// warm key light with real shadows
	ADirectionalLight* Sun = World->SpawnActor<ADirectionalLight>(
		FVector(0.f, 0.f, 3000.f), FRotator(-46.f, 35.f, 0.f), Params);
	if (Sun && Sun->GetLightComponent())
	{
		Sun->GetLightComponent()->SetIntensity(6.5f);
		Sun->GetLightComponent()->SetLightColor(FLinearColor(1.0f, 0.94f, 0.84f));
		Sun->GetLightComponent()->SetCastShadows(true);
		Sun->GetLightComponent()->SetShadowBias(1.0f);
		Sun->GetLightComponent()->SetShadowSlopeBias(2.0f);
		Sun->GetLightComponent()->SetMobility(EComponentMobility::Movable);
	}

	// ambient fill so the shaded side of the stand is not black
	ASkyLight* Sky = World->SpawnActor<ASkyLight>(FVector(0.f, 0.f, 1500.f), FRotator::ZeroRotator, Params);
	if (Sky && Sky->GetLightComponent())
	{
		Sky->GetLightComponent()->SetIntensity(1.6f);
		Sky->GetLightComponent()->SetMobility(EComponentMobility::Movable);
		Sky->GetLightComponent()->SetRealTimeCapture(true);
		Sky->GetLightComponent()->RecaptureSky();
	}

	// dark unlit band behind the top of the crowd, so the stands separate from the sky
	const FLinearColor Night(0.012f, 0.014f, 0.022f);
	for (int32 S = 0; S < 2; ++S)
	{
		const float Dir = (S == 0) ? 1.f : -1.f;
		const float Y = Dir * (HalfWidth + 250.f + 10 * 105.f + 260.f);
		AddBox(FVector(0.f, Y, 700.f), FVector(HalfLength * 2.f + 1600.f, 40.f, 1400.f), Night, false, false);
	}
}

void ARLPitch::AddStands()
{
	const FLinearColor Concrete(0.15f, 0.16f, 0.19f);
	const FLinearColor ConcreteDark(0.07f, 0.08f, 0.10f);

	// crowd palette: mostly dark clothing with colour pops, so it reads as a crowd not a colour wall
	static const FLinearColor Palette[10] = {
		FLinearColor(0.035f, 0.04f, 0.06f), FLinearColor(0.08f, 0.09f, 0.13f),
		FLinearColor(0.17f, 0.18f, 0.21f), FLinearColor(0.50f, 0.50f, 0.49f),
		FLinearColor(0.40f, 0.09f, 0.11f), FLinearColor(0.50f, 0.24f, 0.09f),
		FLinearColor(0.09f, 0.22f, 0.26f), FLinearColor(0.42f, 0.37f, 0.13f),
		FLinearColor(0.20f, 0.16f, 0.30f), FLinearColor(0.26f, 0.27f, 0.29f) };
	for (int32 i = 0; i < 10; ++i) { MakeCrowdGroup(Palette[i]); }
	CrowdHeadGroup = MakeCrowdGroup(FLinearColor(0.07f, 0.06f, 0.06f));
	if (CrowdHeadGroup) { CrowdGroups.Remove(CrowdHeadGroup); }

	const int32 Tiers = 10;
	const float TierRise = 70.f;
	const float TierDepth = 105.f;

	// ORDER 1: crowd from the director's spawner, each row seated on its own tread
	{
		USkeletalMesh* SpecMesh = LoadObject<USkeletalMesh>(nullptr, TEXT("/Game/Mannequin/Character/Mesh/SK_Mannequin.SK_Mannequin"));
		UAnimSequence* SpecIdle = LoadObject<UAnimSequence>(nullptr, TEXT("/Game/Mannequin/Animations/ThirdPersonIdle.ThirdPersonIdle"));
		UMaterialInterface* KitBase = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Materials/M_Kit.M_Kit"));
		UWorld* World = GetWorld();
		if (SpecMesh && SpecIdle && KitBase && World)
		{
			UMaterialInstanceDynamic* MA = UMaterialInstanceDynamic::Create(KitBase, this);
			MA->SetVectorParameterValue(TEXT("Color"), FLinearColor(2.4f, 0.75f, 0.18f));
			UMaterialInstanceDynamic* MB = UMaterialInstanceDynamic::Create(KitBase, this);
			MB->SetVectorParameterValue(TEXT("Color"), FLinearColor(0.16f, 1.15f, 2.4f));
			const float Spread = HalfLength * 1.1f;
			for (int32 Side = 0; Side < 2; ++Side)
			{
				const float DirS = (Side == 0) ? 1.f : -1.f;
				FActorSpawnParameters SP;
				SP.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
				ACrowdSpawner* Spawner = World->SpawnActor<ACrowdSpawner>(FVector::ZeroVector, FRotator::ZeroRotator, SP);
				if (!Spawner) { continue; }
				Spawner->SpectatorMesh = SpecMesh;
				Spawner->IdleAnimation = SpecIdle;
				Spawner->MaterialVariantA = MA;
				Spawner->MaterialVariantB = MB;
				Spawner->Rows = 2;
				Spawner->SeatsPerRow = 12;
				Spawner->RowDepth = 210.f;
				Spawner->RowRise = 140.f;
				Spawner->SeatSpacing = Spread / 11.f;
				Spawner->ScaleMinimum = 0.72f;
				Spawner->ScaleMaximum = 0.78f;
				Spawner->RandomSeed = 1234 + Side;
				Spawner->FirstRowLocation = FVector(0.f, 0.f, 165.f);
				Spawner->SetActorLocation(FVector(0.f, DirS * (HalfWidth + 250.f + 133.f), 0.f));
				Spawner->SetActorRotation(FRotator(0.f, (Side == 0) ? -90.f : 90.f, 0.f));
				Spawner->BuildCrowd();
			}
		}
	}

	// side stands: raked bowl of steps, two rows of people on every tier
	for (int32 S = 0; S < 2; ++S)
	{
		const float Dir = (S == 0) ? 1.f : -1.f;
		const float Y0 = Dir * (HalfWidth + 250.f);
		const float Len = HalfLength * 2.f + 1300.f;
		const int32 Cols = 132;
		for (int32 T = 0; T < Tiers; ++T)
		{
			const float ZTop = 95.f + T * TierRise;
			const float Y = Y0 + Dir * (T * TierDepth + TierDepth * 0.5f);
			AddBox(FVector(0.f, Y, ZTop * 0.5f), FVector(Len, TierDepth, ZTop), Concrete, false, true);
			for (int32 Row = 0; Row < 2; ++Row)
			{
				const float YY = Y0 + Dir * (T * TierDepth + 28.f + Row * 48.f);
				for (int32 I = 0; I < Cols; ++I)
				{
					const float X = -Len * 0.5f + 32.f + I * 40.f;
					const int32 H = T * 7331 + I * 977 + Row * 131 + S * 17;
					if ((H % 11) == 0) { continue; }
					AddCrowdInstance(X + (float)(H % 13) - 6.f, YY, ZTop + 17.f, H);
				}
			}
		}
		const float YBack = Y0 + Dir * (Tiers * TierDepth + 40.f);
		AddBox(FVector(0.f, YBack, 430.f), FVector(Len, 80.f, 860.f), ConcreteDark, false, true);
		AddBox(FVector(0.f, YBack + Dir * 60.f, 905.f), FVector(Len, 200.f, 70.f), ConcreteDark, false, true);
	}

	// end stands behind both goals, same rake, shorter run
	for (int32 S = 0; S < 2; ++S)
	{
		const float Dir = (S == 0) ? 1.f : -1.f;
		const float X0 = Dir * (HalfLength + 260.f);
		const float Len = HalfWidth * 2.f + 1000.f;
		const int32 Cols = 86;
		for (int32 T = 0; T < Tiers; ++T)
		{
			const float ZTop = 95.f + T * TierRise;
			const float X = X0 + Dir * (T * TierDepth + TierDepth * 0.5f);
			AddBox(FVector(X, 0.f, ZTop * 0.5f), FVector(TierDepth, Len, ZTop), Concrete, false, true);
			for (int32 Row = 0; Row < 2; ++Row)
			{
				const float XX = X0 + Dir * (T * TierDepth + 28.f + Row * 48.f);
				for (int32 I = 0; I < Cols; ++I)
				{
					const float Y = -Len * 0.5f + 32.f + I * 40.f;
					const int32 H = T * 5471 + I * 613 + Row * 89 + S * 29;
					if ((H % 11) == 0) { continue; }
					AddCrowdInstance(XX, Y + (float)(H % 13) - 6.f, ZTop + 17.f, H);
				}
			}
		}
		const float XBack = X0 + Dir * (Tiers * TierDepth + 40.f);
		AddBox(FVector(XBack, 0.f, 430.f), FVector(80.f, Len, 860.f), ConcreteDark, false, true);
		AddBox(FVector(XBack + Dir * 60.f, 0.f, 905.f), FVector(200.f, Len, 70.f), ConcreteDark, false, true);
	}

	// corner fillers close the bowl so no daylight leaks between stands
	for (int32 C = 0; C < 4; ++C)
	{
		const float CX = ((C & 1) ? 1.f : -1.f) * (HalfLength + 880.f);
		const float CY = ((C & 2) ? 1.f : -1.f) * (HalfWidth + 880.f);
		AddBox(FVector(CX, CY, 430.f), FVector(700.f, 700.f, 860.f), ConcreteDark, false, true);
	}

	// floodlight pylons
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

	// low warm key sun: one strong direction so players cast real shadows across the pitch
	ADirectionalLight* Sun = World->SpawnActor<ADirectionalLight>(FVector(0.f, 0.f, 3000.f), FRotator(-19.f, 42.f, 0.f), Params);
	if (Sun)
	{
		if (UDirectionalLightComponent* LightComp = Cast<UDirectionalLightComponent>(Sun->GetLightComponent()))
		{
			LightComp->SetMobility(EComponentMobility::Movable);
			LightComp->SetIntensity(7.5f);
			LightComp->SetCastShadows(true);
			LightComp->LightSourceAngle = 0.9f;
			LightComp->SetLightColor(FLinearColor(1.f, 0.90f, 0.74f));
			LightComp->SetForwardShadingPriority(1);
			LightComp->DynamicShadowDistanceMovableLight = 14000.f;
			LightComp->DynamicShadowCascades = 4;
		}
	}

	// very low ambient fills only: the flat overcast look came from flooding the scene with these
	ADirectionalLight* Fill = World->SpawnActor<ADirectionalLight>(FVector(0.f, 0.f, 2500.f), FRotator(-22.f, 175.f, 0.f), Params);
	if (Fill)
	{
		if (UDirectionalLightComponent* FillComp = Cast<UDirectionalLightComponent>(Fill->GetLightComponent()))
		{
			FillComp->SetMobility(EComponentMobility::Movable);
			FillComp->SetIntensity(0.55f);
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
			RimComp->SetIntensity(0.35f);
			RimComp->SetLightColor(FLinearColor(1.f, 0.85f, 0.7f));
			RimComp->SetCastShadows(false);
			RimComp->SetForwardShadingPriority(0);
		}
	}

	World->SpawnActor<ASkyAtmosphere>(FVector::ZeroVector, FRotator::ZeroRotator, Params);

	// haze that sits the far stand back instead of leaving it a hard wall
	AExponentialHeightFog* Fog = World->SpawnActor<AExponentialHeightFog>(FVector(0.f, 0.f, 120.f), FRotator::ZeroRotator, Params);
	if (Fog)
	{
		if (UExponentialHeightFogComponent* FogComp = Fog->GetComponent())
		{
			FogComp->SetFogDensity(0.014f);
			FogComp->SetFogHeightFalloff(0.30f);
			FogComp->SetFogInscatteringColor(FLinearColor(0.60f, 0.68f, 0.82f));
			FogComp->SetStartDistance(1800.f);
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
			SkyComp->SetIntensity(1.0f);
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
		PP->Settings.AutoExposureBias = 0.15f;
		PP->Settings.bOverride_AutoExposureMinBrightness = true;
		PP->Settings.AutoExposureMinBrightness = 0.95f;
		PP->Settings.bOverride_AutoExposureMaxBrightness = true;
		PP->Settings.AutoExposureMaxBrightness = 1.25f;
		PP->Settings.bOverride_ColorSaturation = true;
		PP->Settings.ColorSaturation = FVector4(1.12f, 1.12f, 1.12f, 1.f);
		PP->Settings.bOverride_ColorContrast = true;
		PP->Settings.ColorContrast = FVector4(1.12f, 1.12f, 1.12f, 1.f);
		PP->Settings.bOverride_BloomIntensity = true;
		PP->Settings.BloomIntensity = 0.65f;
		PP->Settings.bOverride_VignetteIntensity = true;
		PP->Settings.VignetteIntensity = 0.38f;
		PP->Settings.bOverride_FilmGrainIntensity = true;
		PP->Settings.FilmGrainIntensity = 0.05f;
		PP->Settings.bOverride_ColorGamma = true;
		PP->Settings.ColorGamma = FVector4(1.03f, 1.0f, 0.96f, 1.f);
	}
}

void ARLPitch::BeginPlay()
{
	Super::BeginPlay();

	const FLinearColor GrassDark(0.022f, 0.062f, 0.036f);
	const FLinearColor GrassLight(0.028f, 0.080f, 0.044f);
	const FLinearColor LineCol(0.92f, 0.95f, 0.92f);

	// ground slab (collides)
	AddBox(FVector(0.f, 0.f, -12.f), FVector(HalfLength * 2.f + 900.f, HalfWidth * 2.f + 900.f, 24.f), GrassDark, true, true);

	// mown stripes
	const int32 StripeCount = 7;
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
		GrassA->SetVectorParameterValue(TEXT("Tint"), FLinearColor(0.255f, 0.305f, 0.185f));
		GrassB->SetVectorParameterValue(TEXT("Tint"), FLinearColor(0.235f, 0.285f, 0.172f));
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
	AddStadiumLighting();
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
