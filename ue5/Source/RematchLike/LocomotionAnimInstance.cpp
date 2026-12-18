#include "LocomotionAnimInstance.h"

#include "Animation/BlendSpace.h"
#include "GameFramework/Pawn.h"

void ULocomotionAnimInstance::NativeInitializeAnimation()
{
	Super::NativeInitializeAnimation();
	CachedPawn = TryGetPawnOwner();
}

void ULocomotionAnimInstance::NativeUpdateAnimation(float DeltaSeconds)
{
	Super::NativeUpdateAnimation(DeltaSeconds);

	if (!IsValid(CachedPawn))
	{
		CachedPawn = TryGetPawnOwner();
	}

	if (!IsValid(CachedPawn))
	{
		Speed = 0.0f;
		return;
	}

	const FVector Velocity = CachedPawn->GetVelocity();
	Speed = FVector(Velocity.X, Velocity.Y, 0.0f).Size();
}
