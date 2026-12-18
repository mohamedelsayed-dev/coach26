#include "RLCharacter.h"
#include "Components/SkeletalMeshComponent.h"
#include "Animation/AnimSequence.h"
#include "Engine/SkeletalMesh.h"
#include "RLGameMode.h"
#include "RLBall.h"
#include "RLPitch.h"
#include "AIController.h"
#include "Components/CapsuleComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Components/TextRenderComponent.h"
#include "Components/SceneComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/Controller.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "UObject/ConstructorHelpers.h"
#include "Kismet/GameplayStatics.h"

namespace
{
	UStaticMeshComponent* MakePart(AActor* Owner, USceneComponent* Parent, const TCHAR* Name,
		UStaticMesh* Mesh, const FVector& Loc, const FVector& Size, USceneComponent** Out = nullptr)
	{
		UStaticMeshComponent* Comp = Owner->CreateDefaultSubobject<UStaticMeshComponent>(Name);
		Comp->SetupAttachment(Parent);
		if (Mesh && !Owner->HasAnyFlags(RF_ClassDefaultObject)) { Comp->SetStaticMesh(Mesh); }
		Comp->SetRelativeLocation(Loc);
		// engine primitives are 100 uu across, so scale is size in cm / 100
		Comp->SetRelativeScale3D(Size / 100.f);
		if (!Owner->HasAnyFlags(RF_ClassDefaultObject)) { Comp->SetCollisionEnabled(ECollisionEnabled::NoCollision); }
		Comp->SetCastShadow(true);
		if (Out) { *Out = Comp; }
		return Comp;
	}
}

ARLCharacter::ARLCharacter()
{
	PrimaryActorTick.bCanEverTick = true;
	GetCapsuleComponent()->InitCapsuleSize(30.f, 88.f);

	static ConstructorHelpers::FObjectFinder<UStaticMesh> CubeMesh(TEXT("/Engine/BasicShapes/Cube.Cube"));
	static ConstructorHelpers::FObjectFinder<UStaticMesh> SphereMesh(TEXT("/Engine/BasicShapes/Sphere.Sphere"));
	static ConstructorHelpers::FObjectFinder<UStaticMesh> CylMesh(TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
	UStaticMesh* Cube = CubeMesh.Succeeded() ? CubeMesh.Object : nullptr;
	UStaticMesh* Sphere = SphereMesh.Succeeded() ? SphereMesh.Object : nullptr;
	UStaticMesh* Cyl = CylMesh.Succeeded() ? CylMesh.Object : nullptr;

	USceneComponent* Cap = GetCapsuleComponent();

	// rounded body: cylinders and spheres instead of slabs, so the silhouette reads as a person
	LegLPivot = CreateDefaultSubobject<USceneComponent>(TEXT("LegLPivot"));
	LegLPivot->SetupAttachment(Cap);
	LegLPivot->SetRelativeLocation(FVector(0.f, -11.f, -30.f));
	LegLMesh = MakePart(this, LegLPivot, TEXT("LegL"), Cyl, FVector(0.f, 0.f, -26.f), FVector(14.5f, 14.5f, 52.f));
	SockLMesh = MakePart(this, LegLPivot, TEXT("SockL"), Cyl, FVector(0.f, 0.f, -44.f), FVector(15.f, 15.f, 20.f));
	BootLMesh = MakePart(this, LegLPivot, TEXT("BootL"), Cube, FVector(4.f, 0.f, -53.f), FVector(24.f, 16.f, 9.f));

	LegRPivot = CreateDefaultSubobject<USceneComponent>(TEXT("LegRPivot"));
	LegRPivot->SetupAttachment(Cap);
	LegRPivot->SetRelativeLocation(FVector(0.f, 11.f, -30.f));
	LegRMesh = MakePart(this, LegRPivot, TEXT("LegR"), Cyl, FVector(0.f, 0.f, -26.f), FVector(14.5f, 14.5f, 52.f));
	SockRMesh = MakePart(this, LegRPivot, TEXT("SockR"), Cyl, FVector(0.f, 0.f, -44.f), FVector(15.f, 15.f, 20.f));
	BootRMesh = MakePart(this, LegRPivot, TEXT("BootR"), Cube, FVector(4.f, 0.f, -53.f), FVector(24.f, 16.f, 9.f));

	HipsMesh = MakePart(this, Cap, TEXT("Hips"), Cyl, FVector(0.f, 0.f, -14.f), FVector(30.f, 24.f, 24.f));
	TorsoMesh = MakePart(this, Cap, TEXT("Torso"), Cyl, FVector(0.f, 0.f, 22.f), FVector(44.f, 33.f, 66.f));
	ChestMesh = MakePart(this, Cap, TEXT("Chest"), Sphere, FVector(0.f, 0.f, 50.f), FVector(45.f, 33.f, 28.f));
	NeckMesh = MakePart(this, Cap, TEXT("Neck"), Cyl, FVector(0.f, 0.f, 54.f), FVector(11.f, 11.f, 12.f));
	// face card on the mannequin head: engine primitives are built with CreateDefaultSubobject, which is the only form that registers in a constructor
	FaceMesh = MakePart(this, Cap, TEXT("Face"), Cube, FVector(60.f, 0.f, 82.f), FVector(4.f, 40.f, 40.f));

	ArmLPivot = CreateDefaultSubobject<USceneComponent>(TEXT("ArmLPivot"));
	ArmLPivot->SetupAttachment(Cap);
	ArmLPivot->SetRelativeLocation(FVector(0.f, -21.f, 44.f));
	ArmLMesh = MakePart(this, ArmLPivot, TEXT("ArmL"), Cyl, FVector(0.f, 0.f, -11.f), FVector(11.5f, 11.5f, 24.f));
	ForearmLMesh = MakePart(this, ArmLPivot, TEXT("ForearmL"), Cyl, FVector(0.f, 0.f, -29.f), FVector(10.f, 10.f, 20.f));
	HandLMesh = MakePart(this, ArmLPivot, TEXT("HandL"), Sphere, FVector(0.f, 0.f, -42.f), FVector(10.f, 10.f, 11.f));

	ArmRPivot = CreateDefaultSubobject<USceneComponent>(TEXT("ArmRPivot"));
	ArmRPivot->SetupAttachment(Cap);
	ArmRPivot->SetRelativeLocation(FVector(0.f, 21.f, 44.f));
	ArmRMesh = MakePart(this, ArmRPivot, TEXT("ArmR"), Cyl, FVector(0.f, 0.f, -11.f), FVector(11.5f, 11.5f, 24.f));
	ForearmRMesh = MakePart(this, ArmRPivot, TEXT("ForearmR"), Cyl, FVector(0.f, 0.f, -29.f), FVector(10.f, 10.f, 20.f));
	HandRMesh = MakePart(this, ArmRPivot, TEXT("HandR"), Sphere, FVector(0.f, 0.f, -42.f), FVector(10.f, 10.f, 11.f));

	HeadMesh = MakePart(this, Cap, TEXT("Head"), Sphere, FVector(0.f, 0.f, 65.f), FVector(24.f, 24.f, 27.f));

	HairMesh = MakePart(this, Cap, TEXT("Hair"), Sphere, FVector(0.f, 0.f, 70.f), FVector(24.5f, 24.5f, 17.f));

	// rigged mannequin body from the engine template, used instead of the primitives when it loads
	SkeletalBody = CreateDefaultSubobject<USkeletalMeshComponent>(TEXT("SkeletalBody"));
	SkeletalBody->SetupAttachment(Cap);
	SkeletalBody->SetRelativeLocation(FVector(0.f, 0.f, -88.f));
	SkeletalBody->SetRelativeRotation(FRotator(0.f, -90.f, 0.f));
	if (!HasAnyFlags(RF_ClassDefaultObject)) { SkeletalBody->SetCollisionEnabled(ECollisionEnabled::NoCollision); }
	SkeletalBody->SetCastShadow(true);
	SkeletalBody->SetVisibility(false);

	bUseControllerRotationYaw = false;
	GetCharacterMovement()->bOrientRotationToMovement = true;
	GetCharacterMovement()->RotationRate = FRotator(0.f, 640.f, 0.f);
	GetCharacterMovement()->MaxWalkSpeed = 720.f;
	GetCharacterMovement()->BrakingDecelerationWalking = 2400.f;

	AIControllerClass = AAIController::StaticClass();
	AutoPossessAI = EAutoPossessAI::PlacedInWorldOrSpawned;
}

void ARLCharacter::BeginPlay()
{
	Super::BeginPlay();

	if (FaceMesh)
	{
		UE_LOG(LogTemp, Warning, TEXT("FACEAT start mesh=%s reg=%d vis=%d loc=%s rel=%s scale=%s mat=%s"),
			FaceMesh->GetStaticMesh() ? *FaceMesh->GetStaticMesh()->GetName() : TEXT("none"),
			FaceMesh->IsRegistered() ? 1 : 0, FaceMesh->IsVisible() ? 1 : 0,
			*FaceMesh->GetComponentLocation().ToString(), *FaceMesh->GetRelativeLocation().ToString(),
			*FaceMesh->GetRelativeScale3D().ToString(),
			FaceMesh->GetMaterial(0) ? *FaceMesh->GetMaterial(0)->GetName() : TEXT("none"));
	}
	else { UE_LOG(LogTemp, Warning, TEXT("FACEAT null")); }
	if (FaceMesh)
	{
		UMaterialInterface* FaceBase = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Materials/M_FaceTex.M_FaceTex"));
		const TCHAR* FacePaths[6] = {
			TEXT("/Game/Art/face_01_light_round.face_01_light_round"),
			TEXT("/Game/Art/face_02_tan_almond.face_02_tan_almond"),
			TEXT("/Game/Art/face_03_olive_narrow.face_03_olive_narrow"),
			TEXT("/Game/Art/face_04_brown_wide.face_04_brown_wide"),
			TEXT("/Game/Art/face_05_deep_upturned.face_05_deep_upturned"),
			TEXT("/Game/Art/face_06_pale_blonde.face_06_pale_blonde") };
		UTexture2D* FaceTex = LoadObject<UTexture2D>(nullptr, FacePaths[FMath::Abs(ShirtNumber * 5 + Team * 2) % 6]);
		if (FaceBase)
		{
			UMaterialInstanceDynamic* FaceMid = UMaterialInstanceDynamic::Create(FaceBase, this);
			if (FaceTex) { FaceMid->SetTextureParameterValue(TEXT("FaceTexture"), FaceTex); }
			FaceMesh->SetMaterial(0, FaceMid);
			UE_LOG(LogTemp, Warning, TEXT("FACEAT mat set base=%s tex=%s"), *FaceBase->GetName(), FaceTex ? *FaceTex->GetName() : TEXT("none"));
		}
		else { UE_LOG(LogTemp, Warning, TEXT("FACEAT no M_FaceTex")); }
	}


	if (!SkeletalBody) { return; }
	// prefer a real MetaHuman body from the engine's MetaHuman plugin content, fall back to the mannequin
	USkeletalMesh* Soldier = LoadObject<USkeletalMesh>(nullptr, TEXT("/Game/Mannequin/Character/Mesh/SK_Mannequin.SK_Mannequin"));
	USkeletalMesh* MhBody = LoadObject<USkeletalMesh>(nullptr, TEXT("/MetaHumanCharacter/Body/IdentityTemplate/SKM_Body.SKM_Body"));
	USkeletalMesh* SkelMesh = Soldier ? Soldier : (MhBody ? MhBody : LoadObject<USkeletalMesh>(nullptr, TEXT("/Game/Mannequin/Character/Mesh/SK_Mannequin.SK_Mannequin")));
	if (Soldier)
	{
		bSoldier = true;
		{ const FBoxSphereBounds B = SkelMesh->GetBounds(); const float LowestZ = B.Origin.Z - B.BoxExtent.Z; const float CapH = GetCapsuleComponent()->GetScaledCapsuleHalfHeight(); SkeletalBody->SetRelativeLocation(FVector(0.f, 0.f, -CapH - LowestZ)); UE_LOG(LogTemp, Warning, TEXT("FEET lowest=%.1f capH=%.1f"), LowestZ, CapH); } SkeletalBody->SetCastShadow(true);
		SkeletalBody->SetRelativeScale3D(FVector(1.f));
		AnimIdle = LoadObject<UAnimSequence>(nullptr, TEXT("/Game/Mannequin/Animations/ThirdPersonIdle.ThirdPersonIdle"));
		AnimWalk = LoadObject<UAnimSequence>(nullptr, TEXT("/Game/Mannequin/Animations/ThirdPersonWalk.ThirdPersonWalk"));
		AnimRun = LoadObject<UAnimSequence>(nullptr, TEXT("/Game/Mannequin/Animations/ThirdPersonRun.ThirdPersonRun"));
	}
	if (!SkelMesh) { return; }
	SkeletalBody->SetSkeletalMesh(SkelMesh);
	// hair and eyes so the head reads as a person at broadcast distance
	if (bSoldier)
	{
		UStaticMesh* Sphere = LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Sphere.Sphere"));
		UMaterialInterface* KitBase = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Materials/M_Kit.M_Kit"));
		if (Sphere && KitBase)
		{
			auto MakeHeadPart = [&](const TCHAR* Name, const FVector& Offset, const FVector& Scale, const FLinearColor& Colour)
			{
				UStaticMeshComponent* Part = NewObject<UStaticMeshComponent>(this, Name);
				Part->SetStaticMesh(Sphere);
				Part->RegisterComponent();
				Part->AttachToComponent(SkeletalBody, FAttachmentTransformRules::KeepRelativeTransform, TEXT("head"));
				Part->SetRelativeLocation(Offset);
				Part->SetRelativeScale3D(Scale);
				Part->SetCollisionEnabled(ECollisionEnabled::NoCollision);
				Part->SetCastShadow(false);
				UMaterialInstanceDynamic* MID = UMaterialInstanceDynamic::Create(KitBase, this);
				MID->SetVectorParameterValue(TEXT("Color"), Colour);
				Part->SetMaterial(0, MID);
				HeadParts.Add(Part);
			};
			MakeHeadPart(TEXT("Hair"), FVector(-2.f, 0.f, 13.f), FVector(0.26f, 0.24f, 0.14f), FLinearColor(0.05f, 0.04f, 0.035f));
			MakeHeadPart(TEXT("EyeL"), FVector(9.f, -4.5f, 6.f), FVector(0.035f), FLinearColor(0.02f, 0.02f, 0.03f));
			MakeHeadPart(TEXT("EyeR"), FVector(9.f, 4.5f, 6.f), FVector(0.035f), FLinearColor(0.02f, 0.02f, 0.03f));
		}
	}
	if (MhBody && !bSoldier)
	{
		SkeletalBody->SetRelativeLocation(FVector(0.f, 0.f, 0.f));
		bMhBody = true;
		if (TorsoMesh)
		{
			TorsoMesh->SetRelativeLocation(FVector(0.f, 0.f, 112.f));
			TorsoMesh->SetRelativeScale3D(FVector(0.62f, 0.46f, 0.95f));
		}
		if (ChestMesh)
		{
			ChestMesh->SetRelativeLocation(FVector(0.f, 0.f, 143.f));
			ChestMesh->SetRelativeScale3D(FVector(0.64f, 0.48f, 0.30f));
		}
		if (ShortsMesh)
		{
			ShortsMesh->SetRelativeLocation(FVector(0.f, 0.f, 95.f));
			ShortsMesh->SetRelativeScale3D(FVector(0.66f, 0.50f, 0.40f));
		}
	}
	if (bMhBody)
	{
		AnimIdle = LoadObject<UAnimSequence>(nullptr, TEXT("/Game/ThirdPersonIdle.ThirdPersonIdle"));
		AnimWalk = LoadObject<UAnimSequence>(nullptr, TEXT("/Game/ThirdPersonWalk.ThirdPersonWalk"));
		AnimRun = LoadObject<UAnimSequence>(nullptr, TEXT("/Game/ThirdPersonRun.ThirdPersonRun"));
	}
	else
	{
		if (!bSoldier)
		{
			AnimIdle = LoadObject<UAnimSequence>(nullptr, TEXT("/Game/Mannequin/Animations/ThirdPersonIdle.ThirdPersonIdle"));
			AnimWalk = LoadObject<UAnimSequence>(nullptr, TEXT("/Game/Mannequin/Animations/ThirdPersonWalk.ThirdPersonWalk"));
			AnimRun = LoadObject<UAnimSequence>(nullptr, TEXT("/Game/Mannequin/Animations/ThirdPersonRun.ThirdPersonRun"));
		}
	}
	SkeletalBody->SetAnimationMode(EAnimationMode::AnimationSingleNode);
	if (AnimIdle) { SkeletalBody->PlayAnimation(AnimIdle, true); CurrentAnim = AnimIdle; }
	UE_LOG(LogTemp, Warning, TEXT("ANIM soldier=%d idle=%s mesh=%s mode=%d"),
		bSoldier ? 1 : 0, AnimIdle ? *AnimIdle->GetName() : TEXT("none"),
		SkeletalBody->GetSkeletalMeshAsset() ? *SkeletalBody->GetSkeletalMeshAsset()->GetName() : TEXT("none"),
		(int32)SkeletalBody->GetAnimationMode());
	SkeletalBody->SetVisibility(true);
	if (SkeletalBody->GetSkeletalMeshAsset())
	{
		const FBoxSphereBounds B = SkeletalBody->GetSkeletalMeshAsset()->GetBounds();
		UE_LOG(LogTemp, Warning, TEXT("BOUNDS origin=%s extent=%s zmin=%.1f zmax=%.1f"), *B.Origin.ToString(), *B.BoxExtent.ToString(), B.Origin.Z - B.BoxExtent.Z, B.Origin.Z + B.BoxExtent.Z);
	}
	ApplyTeamColour();
	for (UStaticMeshComponent* Part : { TorsoMesh, ChestMesh, HipsMesh, NeckMesh, HeadMesh, HairMesh, ShortsMesh,
		LegLMesh, LegRMesh, SockLMesh, SockRMesh, BootLMesh, BootRMesh, ArmLMesh, ArmRMesh, ForearmLMesh, ForearmRMesh, HandLMesh, HandRMesh })
	{
		if (Part) { Part->SetVisibility(false); }
	}
	// the rigged body keeps its own material, so the kit colour is carried by a torso and shorts shell
	if (bMhBody) { BuildKit(); }
	if (bSoldier)
	{
		// the soldier mesh carries all its own geometry, so every primitive shell goes away
		TArray<UStaticMeshComponent*> Statics;
		GetComponents<UStaticMeshComponent>(Statics);
		for (UStaticMeshComponent* Part : Statics)
		{
			if (Part && !HeadParts.Contains(Part)) { Part->DestroyComponent(); }
		}
	}
	if (bMhBody)
	{
		if (TorsoMesh) { TorsoMesh->SetVisibility(false); }
		if (ChestMesh) { ChestMesh->SetVisibility(false); }
		if (ArmLMesh) { ArmLMesh->SetVisibility(false); }
		if (ArmRMesh) { ArmRMesh->SetVisibility(false); }
		if (ShortsMesh) { ShortsMesh->SetVisibility(true); }
	}
	else
	{
		if (TorsoMesh) { TorsoMesh->SetVisibility(true); }
		if (ChestMesh) { ChestMesh->SetVisibility(true); }
		if (ArmLMesh) { ArmLMesh->SetVisibility(true); }
		if (ArmRMesh) { ArmRMesh->SetVisibility(true); }
		if (ShortsMesh) { ShortsMesh->SetVisibility(true); }
	}
}

void ARLCharacter::AnimateMhBody(float DeltaSeconds, float Speed)
{
	// placeholder: the MetaHuman body needs a retargeted animation set before it can replace the mannequin
}

void ARLCharacter::BuildKit()
{
	if (!SkeletalBody || !bMhBody) { return; }
	UStaticMesh* Cube = LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cube.Cube"));
	UStaticMesh* Cyl = LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
	UMaterialInterface* KitBase = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Materials/M_Kit.M_Kit"));
	if (!Cube || !KitBase) { return; }

	const FLinearColor Kit = (Team == 0) ? FLinearColor(0.95f, 0.30f, 0.08f) : FLinearColor(0.04f, 0.48f, 0.92f);
	const FLinearColor ShortsCol = (Team == 0) ? FLinearColor(0.07f, 0.07f, 0.10f) : FLinearColor(0.94f, 0.95f, 0.98f);
	const FLinearColor SockCol = (Team == 0) ? FLinearColor(0.07f, 0.07f, 0.10f) : FLinearColor(0.04f, 0.30f, 0.60f);
	const FLinearColor BootCol(0.04f, 0.04f, 0.05f);

	for (UStaticMeshComponent* Old : KitParts) { if (Old) { Old->DestroyComponent(); } }
	KitParts.Reset();

	auto Add = [&](const TCHAR* BoneList, const FVector& Rel, const FVector& Size, const FLinearColor& Colour, const TCHAR* Name, bool bRound = false)
	{
		FName Bone = NAME_None;
		TArray<FString> Parts;
		FString(BoneList).ParseIntoArray(Parts, TEXT(","), true);
		for (const FString& P : Parts)
		{
			const FName N(*P.TrimStartAndEnd());
			if (SkeletalBody->GetBoneIndex(N) != INDEX_NONE) { Bone = N; break; }
		}
		if (Bone == NAME_None) { UE_LOG(LogTemp, Warning, TEXT("KIT no bone for %s"), Name); return; }
		UStaticMeshComponent* C = NewObject<UStaticMeshComponent>(this);
		C->SetStaticMesh(bRound && Cyl ? Cyl : Cube);
		C->SetCollisionEnabled(ECollisionEnabled::NoCollision);
		C->SetCastShadow(true);
		C->RegisterComponent();
		C->AttachToComponent(SkeletalBody, FAttachmentTransformRules::KeepRelativeTransform, Bone);
		C->SetRelativeLocation(Rel);
		C->SetRelativeScale3D(Size / 100.f);
		if (bRound) { C->SetRelativeRotation(FRotator(90.f, 0.f, 0.f)); }
		UMaterialInstanceDynamic* Mid = UMaterialInstanceDynamic::Create(KitBase, this);
		Mid->SetVectorParameterValue(TEXT("Color"), Colour);
		C->SetMaterial(0, Mid);
		KitParts.Add(C);
		UE_LOG(LogTemp, Warning, TEXT("KIT team=%d %s bone=%s"), Team, Name, *Bone.ToString());
	};

	Add(TEXT("spine_03,spine_02,spine_01,spine"), FVector(-14.f, 0.f, 0.f), FVector(32.f, 28.f, 32.f), Kit, TEXT("shirt"), true);
	Add(TEXT("upperarm_l,leftarm"), FVector(-6.f, 0.f, 0.f), FVector(18.f, 18.f, 26.f), Kit, TEXT("sleeveL"), true);
	Add(TEXT("upperarm_r,rightarm"), FVector(-6.f, 0.f, 0.f), FVector(18.f, 18.f, 26.f), Kit, TEXT("sleeveR"), true);
	Add(TEXT("pelvis,hips"), FVector(0.f, 0.f, 0.f), FVector(38.f, 32.f, 30.f), ShortsCol, TEXT("shorts"), true);
	Add(TEXT("thigh_l,upperleg_l,leftupleg"), FVector(-16.f, 0.f, 0.f), FVector(26.f, 18.f, 18.f), ShortsCol, TEXT("thighL"));
	Add(TEXT("thigh_r,upperleg_r,rightupleg"), FVector(-16.f, 0.f, 0.f), FVector(26.f, 18.f, 18.f), ShortsCol, TEXT("thighR"));
	Add(TEXT("calf_l,lowerleg_l,leftleg"), FVector(-20.f, 0.f, 0.f), FVector(24.f, 13.f, 13.f), SockCol, TEXT("sockL"));
	Add(TEXT("calf_r,lowerleg_r,rightleg"), FVector(-20.f, 0.f, 0.f), FVector(24.f, 13.f, 13.f), SockCol, TEXT("sockR"));
	Add(TEXT("foot_l,leftfoot"), FVector(0.f, 0.f, -3.f), FVector(24.f, 11.f, 9.f), BootCol, TEXT("bootL"));
	Add(TEXT("foot_r,rightfoot"), FVector(0.f, 0.f, -3.f), FVector(24.f, 11.f, 9.f), BootCol, TEXT("bootR"));

	// shirt number on the back
	{
		UTextRenderComponent* Num = NewObject<UTextRenderComponent>(this);
		Num->SetText(FText::AsNumber(ShirtNumber));
		Num->SetTextRenderColor(FLinearColor(0.98f, 0.98f, 0.98f).ToFColor(true));
		Num->SetWorldSize(16.f);
		Num->SetHorizontalAlignment(EHTA_Center);
		Num->SetVerticalAlignment(EVRTA_TextCenter);
		Num->RegisterComponent();
		Num->AttachToComponent(SkeletalBody, FAttachmentTransformRules::KeepRelativeTransform, FName(TEXT("spine_03")));
		Num->SetRelativeLocation(FVector(-2.f, -16.f, -2.f));
		Num->SetRelativeRotation(FRotator(0.f, 180.f, 0.f));
		KitParts.Add(nullptr);
		NumberText = Num;
	}
}

void ARLCharacter::ApplyTeamColour()
{
	if (bSoldier && SkeletalBody)
	{
		UMaterialInterface* RegionBase = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Materials/M_KitRegions.M_KitRegions"));
		if (RegionBase)
		{
			UMaterialInstanceDynamic* Rgn = UMaterialInstanceDynamic::Create(RegionBase, this);
			const bool bHome = (Team == 0);
			Rgn->SetVectorParameterValue(TEXT("Shirt"), bHome ? FLinearColor(0.95f, 0.30f, 0.04f) : FLinearColor(0.04f, 0.45f, 0.90f));
			Rgn->SetVectorParameterValue(TEXT("Shorts"), bHome ? FLinearColor(0.05f, 0.06f, 0.10f) : FLinearColor(0.93f, 0.95f, 0.98f));
			Rgn->SetVectorParameterValue(TEXT("Socks"), bHome ? FLinearColor(0.95f, 0.30f, 0.04f) : FLinearColor(0.04f, 0.45f, 0.90f));
			Rgn->SetVectorParameterValue(TEXT("Boots"), FLinearColor(0.03f, 0.03f, 0.04f));
			Rgn->SetVectorParameterValue(TEXT("Skin"), FLinearColor(0.62f, 0.42f, 0.30f));
			{
				const TCHAR* FP[6] = {
					TEXT("/Game/Art/face_01_light_round.face_01_light_round"),
					TEXT("/Game/Art/face_02_tan_almond.face_02_tan_almond"),
					TEXT("/Game/Art/face_03_olive_narrow.face_03_olive_narrow"),
					TEXT("/Game/Art/face_04_brown_wide.face_04_brown_wide"),
					TEXT("/Game/Art/face_05_deep_upturned.face_05_deep_upturned"),
					TEXT("/Game/Art/face_06_pale_blonde.face_06_pale_blonde") };
				UTexture2D* FaceTex = LoadObject<UTexture2D>(nullptr, FP[FMath::Abs(ShirtNumber * 5 + Team * 2) % 6]);
				if (FParse::Param(FCommandLine::Get(), TEXT("faceprobe"))) { FaceTex = LoadObject<UTexture2D>(nullptr, TEXT("/Game/Art/uvprobe.uvprobe")); }
				if (FaceTex) { Rgn->SetTextureParameterValue(TEXT("FaceTexture"), FaceTex); UE_LOG(LogTemp, Warning, TEXT("KITREGION facetex=%s"), *FaceTex->GetName()); }
			}
			const int32 Slots = FMath::Max(1, SkeletalBody->GetNumMaterials());
			for (int32 Slot = 0; Slot < Slots; ++Slot) { SkeletalBody->SetMaterial(Slot, Rgn); }
			UE_LOG(LogTemp, Warning, TEXT("KITREGION applied slots=%d"), Slots);
			return;
		}
	}
	UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Materials/M_Kit.M_Kit"));
	if (Base) { UE_LOG(LogTemp, Warning, TEXT("KITBASE %s"), *Base->GetName()); }
	if (!Base) { Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial")); }
	if (!Base) { return; }

	auto Paint = [Base, this](UStaticMeshComponent* Comp, const FLinearColor& Colour)
	{
		if (!Comp) { return; }
		UMaterialInstanceDynamic* Mid = UMaterialInstanceDynamic::Create(Base, this);
		Mid->SetVectorParameterValue(TEXT("Color"), Colour);
		Comp->SetMaterial(0, Mid);
	};

	const FLinearColor Kit = (Team == 0) ? FLinearColor(0.95f, 0.30f, 0.04f) : FLinearColor(0.04f, 0.45f, 0.90f);
	const FLinearColor Shorts = (Team == 0) ? FLinearColor(0.09f, 0.08f, 0.12f) : FLinearColor(0.93f, 0.95f, 0.98f);
	const FLinearColor Sock = (Team == 0) ? FLinearColor(0.09f, 0.08f, 0.12f) : FLinearColor(0.05f, 0.28f, 0.50f);
	// per-player variety so ten players do not look cloned
	const FLinearColor Skins[4] = {
		FLinearColor(0.86f, 0.66f, 0.50f), FLinearColor(0.72f, 0.50f, 0.34f),
		FLinearColor(0.54f, 0.36f, 0.24f), FLinearColor(0.36f, 0.23f, 0.15f) };
	const FLinearColor Hairs[4] = {
		FLinearColor(0.08f, 0.06f, 0.05f), FLinearColor(0.30f, 0.18f, 0.09f),
		FLinearColor(0.62f, 0.45f, 0.20f), FLinearColor(0.85f, 0.85f, 0.88f) };
	const int32 Seed = ShirtNumber * 7 + Team * 3;
	const FLinearColor Skin = Skins[Seed % 4];
	const FLinearColor Hair = Hairs[(Seed / 4) % 4];

	Paint(TorsoMesh, Kit);
	Paint(ChestMesh, Kit);
	Paint(ArmLMesh, Kit);
	Paint(ArmRMesh, Kit);
	Paint(HipsMesh, Shorts);
	Paint(ShortsMesh, Shorts);
	Paint(LegLMesh, Skin);
	Paint(LegRMesh, Skin);
	Paint(SockLMesh, Sock);
	Paint(SockRMesh, Sock);
	Paint(BootLMesh, FLinearColor(0.05f, 0.05f, 0.06f));
	Paint(BootRMesh, FLinearColor(0.05f, 0.05f, 0.06f));
	Paint(ForearmLMesh, Skin);
	Paint(ForearmRMesh, Skin);
	Paint(HandLMesh, Skin);
	Paint(HandRMesh, Skin);
	if (SkeletalBody && bMhBody)
	{
		// the MetaHuman body has one material slot: give it skin, and let the kit cubes carry the team colours
		const FLinearColor MhSkin[4] = {
			FLinearColor(0.66f, 0.48f, 0.36f), FLinearColor(0.44f, 0.29f, 0.20f),
			FLinearColor(0.82f, 0.64f, 0.50f), FLinearColor(0.30f, 0.19f, 0.13f) };
		UMaterialInstanceDynamic* SkinMid = UMaterialInstanceDynamic::Create(Base, this);
		if (SkinMid)
		{
			SkinMid->SetVectorParameterValue(TEXT("Color"), MhSkin[FMath::Abs(ShirtNumber + Team * 2) % 4]);
			const int32 NumSlots = FMath::Max(1, SkeletalBody->GetNumMaterials());
			for (int32 Slot = 0; Slot < NumSlots; ++Slot) { SkeletalBody->SetMaterial(Slot, SkinMid); }
			SkeletalBody->MarkRenderStateDirty();
		}
	}
	else if (SkeletalBody)
	{
		UMaterialInstanceDynamic* KitMid = UMaterialInstanceDynamic::Create(Base, this);
		KitMid->SetVectorParameterValue(TEXT("Color"), Kit);
		UMaterialInstanceDynamic* SkinMid = UMaterialInstanceDynamic::Create(Base, this);
		SkinMid->SetVectorParameterValue(TEXT("Color"), Skin);
		const int32 NumSlots = FMath::Max(1, SkeletalBody->GetNumMaterials());
		TArray<UMaterialInterface*> Overrides;
		for (int32 Slot = 0; Slot < NumSlots; ++Slot)
		{
			Overrides.Add(Slot == 0 ? (UMaterialInterface*)KitMid : (UMaterialInterface*)SkinMid);
		}
		SkeletalBody->OverrideMaterials = Overrides;
		for (int32 Slot = 0; Slot < NumSlots; ++Slot) { SkeletalBody->SetMaterial(Slot, KitMid); }
		SkeletalBody->MarkRenderStateDirty();
		UE_LOG(LogTemp, Warning, TEXT("KIT slot0 applied, slots=%d"), NumSlots);
	}
	Paint(NeckMesh, Skin);
	Paint(HeadMesh, Skin);
	Paint(HairMesh, Hair);
	if (FaceMesh)
	{
		UMaterialInterface* FaceBase = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Materials/M_FaceTex.M_FaceTex"));
		const TCHAR* FacePaths[6] = {
			TEXT("/Game/Art/face_01_light_round.face_01_light_round"),
			TEXT("/Game/Art/face_02_tan_almond.face_02_tan_almond"),
			TEXT("/Game/Art/face_03_olive_narrow.face_03_olive_narrow"),
			TEXT("/Game/Art/face_04_brown_wide.face_04_brown_wide"),
			TEXT("/Game/Art/face_05_deep_upturned.face_05_deep_upturned"),
			TEXT("/Game/Art/face_06_pale_blonde.face_06_pale_blonde") };
		UTexture2D* FaceTex = LoadObject<UTexture2D>(nullptr, FacePaths[FMath::Abs(ShirtNumber * 5 + Team * 2) % 6]);
		UE_LOG(LogTemp, Warning, TEXT("FACEDIAG base=%s tex=%s"), FaceBase?*FaceBase->GetName():TEXT("none"), FaceTex?*FaceTex->GetName():TEXT("none"));
		if (UMaterialInterface* Diag = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"))) { FaceMesh->SetMaterial(0, Diag); FaceMesh->SetVisibility(true); UE_LOG(LogTemp, Warning, TEXT("FACEDIAG diagmat set")); }
		if (FaceBase)
		{
			UMaterialInstanceDynamic* FaceMid = UMaterialInstanceDynamic::Create(FaceBase, this);
			if (FaceTex) { FaceMid->SetTextureParameterValue(TEXT("FaceTexture"), FaceTex); }
			FaceMesh->SetMaterial(0, FaceMid);
			FaceMesh->SetVisibility(true);
		}
	}
}

void ARLCharacter::ForceFaceVisible()
{
	if (!FaceMesh) { return; }
	FaceMesh->SetHiddenInGame(false);
	FaceMesh->SetVisibility(true, true);
}

void ARLCharacter::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	ForceFaceVisible();

	const float Speed = GetVelocity().Size2D();

	if (SkeletalBody && SkeletalBody->IsVisible() && !bMhBody)
	{
		UAnimSequence* Want = (Speed < 20.f) ? AnimIdle : (Speed < 320.f ? AnimWalk : AnimRun);
		if (Want && Want != CurrentAnim)
		{
			SkeletalBody->PlayAnimation(Want, true);
			CurrentAnim = Want;
		}
	}
	if (bMhBody) { AnimateMhBody(DeltaSeconds, Speed); }
	if (bMhBody && FaceMesh && SkeletalBody)
	{
		const int32 HeadIdx = SkeletalBody->GetBoneIndex(FName(TEXT("head")));
		if (HeadIdx != INDEX_NONE)
		{
			const FTransform HeadT = SkeletalBody->GetBoneTransform(HeadIdx);
			const FRotator Yaw(0.f, GetActorRotation().Yaw, 0.f);
			const FVector Loc = HeadT.GetLocation() + Yaw.Vector() * 9.5f + FVector(0.f, 0.f, 10.5f);
			FaceMesh->SetWorldLocationAndRotation(Loc, Yaw);
			FaceMesh->SetWorldScale3D(FVector(0.02f, 0.24f, 0.28f));
		}
	}
	if (bMhBody && Team != LastKitTeam) { LastKitTeam = Team; BuildKit(); }

	StridePhase += DeltaSeconds * (2.0f + Speed / 90.f) * (Speed > 20.f ? 1.f : 0.f);
	const float Swing = (Speed > 20.f) ? FMath::Sin(StridePhase) * FMath::Clamp(Speed / 700.f, 0.f, 1.f) * 42.f : 0.f;

	if (LegLPivot) { LegLPivot->SetRelativeRotation(FRotator(Swing, 0.f, 0.f)); }
	if (LegRPivot) { LegRPivot->SetRelativeRotation(FRotator(-Swing, 0.f, 0.f)); }
	if (ArmLPivot) { ArmLPivot->SetRelativeRotation(FRotator(-Swing * 0.75f, 0.f, 0.f)); }
	if (ArmRPivot) { ArmRPivot->SetRelativeRotation(FRotator(Swing * 0.75f, 0.f, 0.f)); }
	if (TorsoMesh) { TorsoMesh->SetRelativeRotation(FRotator(0.f, 0.f, FMath::Sin(StridePhase) * 2.5f)); }

	ARLGameMode* GM = Cast<ARLGameMode>(UGameplayStatics::GetGameMode(this));
	if (!GM || !GM->Ball || GM->bMatchOver) { return; }

	const FVector BallLoc = GM->Ball->GetActorLocation();
	const bool bKeeper = (ShirtNumber == 1);
	const bool bChaser = (GM->GetChaser(Team) == this);
	const bool bSupport = (GM->GetSupport(Team) == this);

	FVector Target = HomePosition;
	if (bKeeper)
	{
		const float OwnGoalX = (Team == 0) ? -ARLPitch::HalfLength + 120.f : ARLPitch::HalfLength - 120.f;
		Target = FVector(OwnGoalX, FMath::Clamp(BallLoc.Y * 0.55f, -220.f, 220.f), HomePosition.Z);
	}
	else if (bChaser)
	{
		Target = BallLoc;
	}
	else if (bSupport)
	{
		const float DirS = (Team == 0) ? 1.f : -1.f;
		Target = FVector(BallLoc.X - DirS * 420.f, BallLoc.Y + 180.f, HomePosition.Z);
	}
	else
	{
		const float DirP = (Team == 0) ? 1.f : -1.f;
		const float Push = FMath::Clamp((BallLoc.X * DirP) * 0.28f, -260.f, 520.f);
		Target = FVector(HomePosition.X + DirP * Push, FMath::Lerp(HomePosition.Y, BallLoc.Y, 0.35f), HomePosition.Z);
	}

	FVector Dir = Target - GetActorLocation();
	Dir.Z = 0.f;
	{
		const float BallDist = FVector::Dist2D(GetActorLocation(), BallLoc);
		KickCooldown = FMath::Max(0.f, KickCooldown - DeltaSeconds);
		const float BallSpeed = GM->Ball->Mesh ? GM->Ball->Mesh->GetPhysicsLinearVelocity().Size() : 0.f;
		if (BallDist < 130.f && KickCooldown <= 0.f && BallSpeed < 900.f)
		{
			KickCooldown = 0.55f;
			const FVector GoalCentre = ARLGameMode::GoalCentre(Team == 0 ? 1 : 0);
			FVector ToGoal = (GoalCentre - BallLoc).GetSafeNormal();
			ToGoal.Z = 0.f;
			const float Mass = GM->Ball->Mesh ? GM->Ball->Mesh->GetMass() : 0.43f;
			GM->Ball->Kick(ToGoal * (Mass * 1250.f) + FVector(0.f, 0.f, Mass * 260.f));
			Stamina = FMath::Max(0.15f, Stamina - 0.05f);
		}
	}
}
