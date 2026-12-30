HAS_SUBMODULES = 3

export ADN_TRAINING_26=$(CURDIR)
export REPO_NAME_EXP=ADN_TRAINING_26

export ADN_COMMON=$(REPO_ROOT)/submodule/adn_common
export ADN_APB=$(REPO_ROOT)/submodule/adn_apb
export ADN_UART=$(REPO_ROOT)/submodule/adn_uart

.PHONY: compile_all_submodules
compile_all_submodules:
	@make -s compile_submodule SUB=adn_common
	@make -s compile_submodule SUB=adn_apb
	@make -s compile_submodule SUB=adn_uart

# @make -s __PRE_SIMULATE__ TOP=$(TOP) TN=$(TN) TC=$(TC)
.PHONY: __PRE_SIMULATE__
__PRE_SIMULATE__:
	@true

# @make -s __POST_SIMULATE__ TOP=$(TOP) TN=$(TN) TC=$(TC)
.PHONY: __POST_SIMULATE__
__POST_SIMULATE__:
	@true
