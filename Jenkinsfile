pipeline {
    agent any

    parameters {
        choice(
            name: 'TF_WORKSPACE',
            choices: ['dev', 'stg', 'prod'],
            description: 'Choose target workspace: dev, stg, or prod'
        )
    }

    environment {
        TF_IMAGE_NAME      = 'tf-aws-cli-nti'
        TF_DIR             = 'terraform'
        AWS_DEFAULT_REGION = 'us-east-1'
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
                        docker build -f Dockerfile.tf -t ${TF_IMAGE_NAME}:${BUILD_NUMBER} .
                        echo "\$DOCKER_PASSWORD" | docker login -u "\$DOCKER_USERNAME" --password-stdin
                        docker tag ${TF_IMAGE_NAME}:${BUILD_NUMBER} \$DOCKER_USERNAME/${TF_IMAGE_NAME}:${BUILD_NUMBER}
                        docker tag ${TF_IMAGE_NAME}:${BUILD_NUMBER} \$DOCKER_USERNAME/${TF_IMAGE_NAME}:latest
                        docker push \$DOCKER_USERNAME/${TF_IMAGE_NAME}:${BUILD_NUMBER}
                        docker push \$DOCKER_USERNAME/${TF_IMAGE_NAME}:latest
                    """
                }
            }
        }

        stage('Terraform Init, Workspace & Plan') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'aws-creds',
                        usernameVariable: 'AWS_ACCESS_KEY_ID',
                        passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                    )
                ]) {
                    sh """
                        set -e
                        docker run --rm \
                          -v "\$(pwd)/${TF_DIR}:/workspace" \
                          -w /workspace \
                          -e AWS_ACCESS_KEY_ID="\$AWS_ACCESS_KEY_ID" \
                          -e AWS_SECRET_ACCESS_KEY="\$AWS_SECRET_ACCESS_KEY" \
                          -e AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION}" \
                          ${TF_IMAGE_NAME}:${BUILD_NUMBER} \
                          sh -c "
                            terraform init -input=false
                            terraform workspace select ${params.TF_WORKSPACE} || terraform workspace new ${params.TF_WORKSPACE}
                            terraform plan -input=false -out=tfplan
                          "
                    """
                }
            }
        }

        stage('Human Delivery Approval') {
            steps {
                input(
                    message: "Approve Terraform Apply (-auto-approve) for workspace '${params.TF_WORKSPACE}'?",
                    ok: "Approve & Deploy",
                    submitterParameter: 'APPROVED_BY'
                )
                echo "Approved by: ${env.APPROVED_BY ?: 'operator'} | Workspace: ${params.TF_WORKSPACE}"
            }
        }

        stage('Terraform Apply (Auto-Approve)') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'aws-creds',
                        usernameVariable: 'AWS_ACCESS_KEY_ID',
                        passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                    )
                ]) {
                    sh """
                        set -e
                        docker run --rm \
                          -v "\$(pwd)/${TF_DIR}:/workspace" \
                          -w /workspace \
                          -e AWS_ACCESS_KEY_ID="\$AWS_ACCESS_KEY_ID" \
                          -e AWS_SECRET_ACCESS_KEY="\$AWS_SECRET_ACCESS_KEY" \
                          -e AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION}" \
                          ${TF_IMAGE_NAME}:${BUILD_NUMBER} \
                          sh -c "
                            terraform workspace select ${params.TF_WORKSPACE}
                            terraform apply -auto-approve -input=false tfplan
                            terraform output
                          "
                    """
                }
            }
        }
    }

    post {
        always {
            sh "docker logout || true"
        }
        success {
            echo "Deployment succeeded on workspace '${params.TF_WORKSPACE}'!"
        }
        failure {
            echo "Pipeline failed on workspace '${params.TF_WORKSPACE}'."
        }
    }
}
