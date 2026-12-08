pipeline {
    agent any

    parameters {
        choice(
            name: 'WORKSPACE',
            choices: ['dev', 'stg', 'prod'],
            description: 'Select Terraform workspace (dev, stg, prod)'
        )
        string(
            name: 'TF_IMAGE_TAG',
            defaultValue: 'latest',
            description: 'Tag for custom Terraform + AWS CLI Docker image'
        )
    }

    environment {
        AWS_DEFAULT_REGION = 'us-east-1'
        TF_DIR = 'terraform'
    }

    stages {
        stage('Build & Push Custom TF Image') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'docker',
                        usernameVariable: 'DOCKER_USERNAME',
                        passwordVariable: 'DOCKER_PASSWORD'
                    )
                ]) {
                    sh """
                        set -e
                        IMAGE_REPO="\${DOCKER_USERNAME}/tf-aws-cli-nti"
                        TAG="\${BUILD_NUMBER}"
                        docker build -f Dockerfile.tf -t "tf-aws-cli-nti:\${TAG}" .
                        echo "\${DOCKER_PASSWORD}" | docker login -u "\${DOCKER_USERNAME}" --password-stdin
                        docker tag "tf-aws-cli-nti:\${TAG}" "\${IMAGE_REPO}:\${TAG}"
                        docker tag "tf-aws-cli-nti:\${TAG}" "\${IMAGE_REPO}:latest"
                        docker push "\${IMAGE_REPO}:\${TAG}"
                        docker push "\${IMAGE_REPO}:latest"
                    """
                }
            }
        }

        stage('Terraform Init, Workspace & Plan') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'aws-access-key-id',
                        usernameVariable: 'AWS_ACCESS_KEY_ID',
                        passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                    ),
                    usernamePassword(
                        credentialsId: 'docker',
                        usernameVariable: 'DOCKER_USERNAME',
                        passwordVariable: 'DOCKER_PASSWORD'
                    )
                ]) {
                    sh """
                        set -e
                        IMAGE="\${DOCKER_USERNAME}/tf-aws-cli-nti:\${BUILD_NUMBER}"
                        CONTAINER_NAME="tf-plan-\${BUILD_TAG}"
                        docker pull "\${IMAGE}"
                        docker run -d --name "\${CONTAINER_NAME}" \
                            -e AWS_ACCESS_KEY_ID="\${AWS_ACCESS_KEY_ID}" \
                            -e AWS_SECRET_ACCESS_KEY="\${AWS_SECRET_ACCESS_KEY}" \
                            -e AWS_DEFAULT_REGION="\${AWS_DEFAULT_REGION}" \
                            -w /workspace \
                            "\${IMAGE}" \
                            sleep 3600
                        docker cp . "\${CONTAINER_NAME}:/workspace"
                        docker exec "\${CONTAINER_NAME}" bash -c "
                            set -e
                            terraform -chdir=${TF_DIR} init -input=false
                            terraform -chdir=${TF_DIR} workspace select ${params.WORKSPACE} || terraform -chdir=${TF_DIR} workspace new ${params.WORKSPACE}
                            terraform -chdir=${TF_DIR} plan -input=false -out=tfplan-${params.WORKSPACE}
                        "
                        docker cp "\${CONTAINER_NAME}:/workspace/${TF_DIR}/." "./${TF_DIR}/"
                        docker rm -f "\${CONTAINER_NAME}"
                    """
                }
            }
        }

        stage('Human Delivery Approval') {
            steps {
                input message: "Approve Terraform Apply (-auto-approve) for workspace '${params.WORKSPACE}'?", ok: "Proceed"
            }
        }

        stage('Terraform Apply (Auto-Approve)') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'aws-access-key-id',
                        usernameVariable: 'AWS_ACCESS_KEY_ID',
                        passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                    ),
                    usernamePassword(
                        credentialsId: 'docker',
                        usernameVariable: 'DOCKER_USERNAME',
                        passwordVariable: 'DOCKER_PASSWORD'
                    )
                ]) {
                    sh """
                        set -e
                        IMAGE="\${DOCKER_USERNAME}/tf-aws-cli-nti:\${BUILD_NUMBER}"
                        CONTAINER_NAME="tf-apply-\${BUILD_TAG}"
                        docker pull "\${IMAGE}"
                        docker run -d --name "\${CONTAINER_NAME}" \
                            -e AWS_ACCESS_KEY_ID="\${AWS_ACCESS_KEY_ID}" \
                            -e AWS_SECRET_ACCESS_KEY="\${AWS_SECRET_ACCESS_KEY}" \
                            -e AWS_DEFAULT_REGION="\${AWS_DEFAULT_REGION}" \
                            -w /workspace \
                            "\${IMAGE}" \
                            sleep 3600
                        docker cp . "\${CONTAINER_NAME}:/workspace"
                        docker exec "\${CONTAINER_NAME}" bash -c "
                            set -e
                            terraform -chdir=${TF_DIR} init -input=false
                            terraform -chdir=${TF_DIR} workspace select ${params.WORKSPACE} || terraform -chdir=${TF_DIR} workspace new ${params.WORKSPACE}
                            terraform -chdir=${TF_DIR} apply -input=false -auto-approve tfplan-${params.WORKSPACE}
                            terraform -chdir=${TF_DIR} output
                        "
                        docker rm -f "\${CONTAINER_NAME}"
                    """
                }
            }
        }
    }

    post {
        always {
            sh "docker rm -f tf-plan-\${BUILD_TAG} tf-apply-\${BUILD_TAG} 2>/dev/null || true"
            sh "docker logout || true"
        }
        success {
            echo "Pipeline succeeded on workspace '${params.WORKSPACE}'."
        }
        failure {
            echo "Pipeline failed on workspace '${params.WORKSPACE}'."
        }
    }
}
